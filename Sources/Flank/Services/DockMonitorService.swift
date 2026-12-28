import AppKit
import Combine
import FlankCore
import Foundation
import UniformTypeIdentifiers

@MainActor
final class DockMonitorService: ObservableObject {
    @Published private(set) var items: [DockItem] = []

    private var pinnedApps: [PinnedDockApp] = []
    private var iconCache: [String: NSImage] = [:]
    private var workspaceObservers: [NSObjectProtocol] = []
    private var prefsSource: DispatchSourceFileSystemObject?
    private var prefsFileDescriptor: Int32 = -1
    private var trashSource: DispatchSourceFileSystemObject?
    private var trashFileDescriptor: Int32 = -1
    private var pendingReloadWorkItem: DispatchWorkItem?
    private var pendingTrashWorkItem: DispatchWorkItem?
    private var lastDockPlistSignature: DockPlistSignature?
    private var cachedTrashFull = false
    private var trashAccessDenied = false

    private let selfBundleIdentifier: String? = Bundle.main.bundleIdentifier

    private struct DockPlistSignature: Equatable {
        let modificationDate: Date?
        let fileSize: UInt64
        let inode: UInt64?
    }

    init() {
        reloadPinnedAndItems(force: true)
        observeWorkspace()
        watchDockPreferences()
        watchTrashDirectory()
    }

    deinit {
        for observer in workspaceObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        prefsSource?.cancel()
        trashSource?.cancel()
        pendingReloadWorkItem?.cancel()
        pendingTrashWorkItem?.cancel()
    }

    /// Reloads pinned apps from `com.apple.dock.plist` only when the file's
    /// modification date or size actually changed (unless `force` is true).
    func reloadPinnedAndItems(force: Bool = false) {
        let plistURL = DockPlistParser.defaultPlistURL
        let currentSignature = readPlistSignature(for: plistURL)

        if !force, let currentSignature, currentSignature == lastDockPlistSignature {
            return
        }

        lastDockPlistSignature = currentSignature
        pinnedApps = DockPlistParser.loadPinnedApps(from: plistURL, validateExists: true)
        refreshTrashState(force: force)
        rebuildItems()
    }

    func rebuildItems() {
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .map { app in
                RunningAppInfo(
                    bundleIdentifier: app.bundleIdentifier,
                    name: app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? "App",
                    bundleURL: app.bundleURL,
                    isActive: app.isActive,
                    isHidden: app.isHidden
                )
            }

        let built = DockItemsBuilder.build(
            pinnedApps: pinnedApps,
            runningApps: running,
            selfBundleIdentifier: selfBundleIdentifier,
            isTrashFull: cachedTrashFull
        )
        if built != items {
            items = built
            pruneIconCacheIfNeeded()
        }
    }

    func icon(for item: DockItem) -> NSImage {
        switch item.kind {
        case .trash:
            let key = item.isTrashFull ? "system:trash:full" : "system:trash:empty"
            if let cached = iconCache[key] { return cached }
            let imageName = item.isTrashFull ? NSImage.trashFullName : NSImage.trashEmptyName
            let fallbackName = item.isTrashFull ? "trash.fill" : "trash"
            let image = NSImage(named: imageName)
                ?? NSImage(systemSymbolName: fallbackName, accessibilityDescription: "Trash")
                ?? NSImage()
            iconCache[key] = image
            return image
        case .finder:
            let path = DockItemsBuilder.finderURL.path
            if let cached = iconCache[path] { return cached }
            let image = NSWorkspace.shared.icon(forFile: path)
            iconCache[path] = image
            return image
        case .application:
            if let url = item.url {
                let path = url.standardizedFileURL.path
                if let cached = iconCache[path] { return cached }
                let image = NSWorkspace.shared.icon(forFile: path)
                iconCache[path] = image
                return image
            }
            if let bid = item.bundleIdentifier,
               let running = runningApplication(for: item),
               let icon = running.icon {
                iconCache[bid] = icon
                return icon
            }
            return NSWorkspace.shared.icon(for: .applicationBundle)
        case .separator:
            return NSImage()
        }
    }

    // MARK: - Actions

    func activateOrLaunch(_ item: DockItem) {
        switch item.kind {
        case .trash:
            openTrash()
        case .finder:
            let running = runningApplication(for: item)
            if let running, running.isHidden {
                running.unhide()
            }
            // Using openApplication from a non-activating panel sends the reopen event
            // and reliably grants focus + raises windows across displays and Spaces.
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: DockItemsBuilder.finderURL, configuration: config) { app, _ in
                guard let target = app ?? running else { return }
                target.activate(options: [.activateAllWindows])
            }
        case .application:
            let running = runningApplication(for: item)
            if let running, running.isHidden {
                running.unhide()
            }
            if let url = item.url {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                NSWorkspace.shared.openApplication(at: url, configuration: config) { app, _ in
                    let target = app ?? running
                    target?.activate(options: [.activateAllWindows])
                }
            } else if let running {
                running.activate(options: [.activateAllWindows])
            }
        case .separator:
            break
        }
    }

    func hide(_ item: DockItem) {
        runningApplication(for: item)?.hide()
    }

    func quit(_ item: DockItem) {
        runningApplication(for: item)?.terminate()
    }

    func revealInFinder(_ item: DockItem) {
        guard let url = item.url else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func openTrash() {
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        guard FileManager.default.fileExists(atPath: trashURL.path),
              NSWorkspace.shared.open(trashURL) else {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Couldn't Open Trash"
            alert.informativeText = "macOS denied access or the Trash folder could not be opened. Check System Settings → Privacy & Security if this persists."
            alert.addButton(withTitle: "OK")
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
            return
        }
    }

    func runningApplication(for item: DockItem) -> NSRunningApplication? {
        if let bid = item.bundleIdentifier {
            if let match = NSRunningApplication.runningApplications(withBundleIdentifier: bid).first {
                return match
            }
        }
        if let targetPath = item.url?.standardizedFileURL.path {
            return NSWorkspace.shared.runningApplications.first {
                $0.bundleURL?.standardizedFileURL.path == targetPath
            }
        }
        return nil
    }

    // MARK: - Observation

    private func observeWorkspace() {
        let center = NSWorkspace.shared.notificationCenter
        let names: [Notification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didDeactivateApplicationNotification,
            NSWorkspace.didHideApplicationNotification,
            NSWorkspace.didUnhideApplicationNotification
        ]
        for name in names {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.rebuildItems()
                }
            }
            workspaceObservers.append(token)
        }
    }

    private func watchDockPreferences() {
        // Watch the parent directory rather than the plist FD directly because `cfprefsd`
        // replaces `com.apple.dock.plist` atomically (new inode on every save).
        // `readPlistSignature` filters out unrelated preference writes via a single stat().
        let prefsDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Preferences")
            .path

        let fd = open(prefsDir, O_EVTONLY)
        guard fd >= 0 else { return }
        prefsFileDescriptor = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            Task { @MainActor in
                self?.schedulePinnedReload()
            }
        }
        source.setCancelHandler { [fd] in
            close(fd)
        }
        source.resume()
        prefsSource = source
    }

    private func watchTrashDirectory() {
        trashSource?.cancel()
        trashSource = nil
        trashFileDescriptor = -1

        let trashPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".Trash")
            .path

        let fd = open(trashPath, O_EVTONLY)
        guard fd >= 0 else { return }
        trashFileDescriptor = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .extend, .attrib, .rename, .delete],
            queue: .main
        )
        source.setEventHandler { [weak self, weak source] in
            guard let source else { return }
            let flags = source.data
            Task { @MainActor in
                guard let self else { return }
                self.scheduleTrashRefresh()
                if flags.contains(.delete) || flags.contains(.rename) {
                    self.watchTrashDirectory()
                }
            }
        }
        source.setCancelHandler { [fd] in
            close(fd)
        }
        source.resume()
        trashSource = source
    }

    private func scheduleTrashRefresh() {
        pendingTrashWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                let previous = self.cachedTrashFull
                self.refreshTrashState(force: false)
                if self.cachedTrashFull != previous {
                    self.rebuildItems()
                }
            }
        }
        pendingTrashWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    private func schedulePinnedReload() {
        pendingReloadWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.reloadPinnedAndItems(force: false)
            }
        }
        pendingReloadWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    private func readPlistSignature(for url: URL) -> DockPlistSignature? {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path) else {
            return nil
        }
        let modDate = attrs[.modificationDate] as? Date
        let fileSize = (attrs[.size] as? NSNumber)?.uint64Value ?? 0
        let inode = (attrs[.systemFileNumber] as? NSNumber)?.uint64Value
        return DockPlistSignature(modificationDate: modDate, fileSize: fileSize, inode: inode)
    }

    private func refreshTrashState(force: Bool) {
        if trashAccessDenied && !force {
            return
        }
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        do {
            let contents = try FileManager.default.contentsOfDirectory(atPath: trashURL.path)
            trashAccessDenied = false
            cachedTrashFull = contents.contains { $0 != ".DS_Store" }
        } catch {
            // Avoid nagging repeatedly if macOS denies Trash access
            trashAccessDenied = true
            cachedTrashFull = false
        }
    }

    private func pruneIconCacheIfNeeded() {
        guard iconCache.count > 64 else { return }
        var keep = Set<String>([
            "system:trash:full",
            "system:trash:empty",
            DockItemsBuilder.finderURL.path
        ])
        for item in items {
            if let path = item.url?.standardizedFileURL.path {
                keep.insert(path)
            }
            if let bid = item.bundleIdentifier {
                keep.insert(bid)
            }
        }
        iconCache = iconCache.filter { keep.contains($0.key) }
    }
}
