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
    private var pendingReloadWorkItem: DispatchWorkItem?

    private let selfBundleIdentifier: String? = Bundle.main.bundleIdentifier

    init() {
        reloadPinnedAndItems()
        observeWorkspace()
        watchDockPreferences()
    }

    deinit {
        for observer in workspaceObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        prefsSource?.cancel()
        pendingReloadWorkItem?.cancel()
    }

    func reloadPinnedAndItems() {
        pinnedApps = DockPlistParser.loadPinnedApps(validateExists: true)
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

        let trashFull = detectTrashFull()
        let built = DockItemsBuilder.build(
            pinnedApps: pinnedApps,
            runningApps: running,
            selfBundleIdentifier: selfBundleIdentifier,
            isTrashFull: trashFull
        )
        if built != items {
            items = built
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
            if let finder = runningApplication(for: item) {
                finder.activate(options: [])
            } else {
                NSWorkspace.shared.openApplication(at: DockItemsBuilder.finderURL, configuration: .init())
            }
        case .application:
            if let running = runningApplication(for: item) {
                if running.isHidden {
                    running.unhide()
                }
                running.activate(options: [])
            } else if let url = item.url {
                let config = NSWorkspace.OpenConfiguration()
                config.activates = true
                NSWorkspace.shared.openApplication(at: url, configuration: config)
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
        if FileManager.default.fileExists(atPath: trashURL.path) {
            NSWorkspace.shared.open(trashURL)
        } else if let fallback = URL(string: "file:///Users/") {
            NSWorkspace.shared.open(fallback)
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

    private func schedulePinnedReload() {
        pendingReloadWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.reloadPinnedAndItems()
            }
        }
        pendingReloadWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    private func detectTrashFull() -> Bool {
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        guard let contents = try? FileManager.default.contentsOfDirectory(atPath: trashURL.path) else {
            return false
        }
        return contents.contains { $0 != ".DS_Store" }
    }
}
