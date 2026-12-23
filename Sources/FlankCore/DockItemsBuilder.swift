import Foundation

public enum DockItemsBuilder {
    public static let finderBundleID = "com.apple.finder"
    public static let finderURL = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")

    /// Merges Finder, pinned macOS Dock apps, extra running regular apps, and Trash
    /// into an ordered, deduplicated list ready for rendering.
    public static func build(
        pinnedApps: [PinnedDockApp],
        runningApps: [RunningAppInfo],
        selfBundleIdentifier: String? = nil,
        isTrashFull: Bool = false
    ) -> [DockItem] {
        var items: [DockItem] = []

        let runningByBundleID = Dictionary(
            grouping: runningApps.filter { $0.bundleIdentifier != nil },
            by: { $0.bundleIdentifier! }
        )
        let runningByPath = Dictionary(
            grouping: runningApps.filter { $0.bundleURL != nil },
            by: { $0.bundleURL!.standardizedFileURL.path }
        )

        func matchRunning(bundleID: String?, url: URL?) -> RunningAppInfo? {
            if let bundleID, let match = runningByBundleID[bundleID]?.first {
                return match
            }
            if let path = url?.standardizedFileURL.path, let match = runningByPath[path]?.first {
                return match
            }
            return nil
        }

        // 1. Finder always pinned at top
        let finderState = matchRunning(bundleID: finderBundleID, url: finderURL)
        items.append(
            DockItem(
                id: "system:finder",
                kind: .finder,
                name: "Finder",
                bundleIdentifier: finderBundleID,
                url: finderURL,
                isPinned: true,
                isRunning: true, // Finder is always running on macOS
                isActive: finderState?.isActive ?? false,
                isHidden: finderState?.isHidden ?? false
            )
        )

        var pinnedBundleIDs = Set<String>([finderBundleID])
        var pinnedPaths = Set<String>([finderURL.standardizedFileURL.path])

        // 2. Pinned Dock apps in exact macOS order
        for app in pinnedApps {
            let path = app.url.standardizedFileURL.path
            if app.bundleIdentifier == finderBundleID || path == finderURL.standardizedFileURL.path {
                continue
            }
            if let selfBundleIdentifier, app.bundleIdentifier == selfBundleIdentifier {
                continue
            }
            if pinnedPaths.contains(path) { continue }
            if let bid = app.bundleIdentifier, pinnedBundleIDs.contains(bid) { continue }

            let running = matchRunning(bundleID: app.bundleIdentifier, url: app.url)
            items.append(
                DockItem(
                    id: "pinned:\(app.bundleIdentifier ?? path)",
                    kind: .application,
                    name: app.name,
                    bundleIdentifier: app.bundleIdentifier,
                    url: app.url,
                    isPinned: true,
                    isRunning: running != nil,
                    isActive: running?.isActive ?? false,
                    isHidden: running?.isHidden ?? false
                )
            )

            pinnedPaths.insert(path)
            if let bid = app.bundleIdentifier {
                pinnedBundleIDs.insert(bid)
            }
        }

        // 3. Running non-pinned regular apps
        var seenExtraKeys = Set<String>()
        let extraRunning = runningApps.filter { app in
            if let selfBundleIdentifier, app.bundleIdentifier == selfBundleIdentifier {
                return false
            }
            if let bid = app.bundleIdentifier, pinnedBundleIDs.contains(bid) {
                return false
            }
            if let path = app.bundleURL?.standardizedFileURL.path, pinnedPaths.contains(path) {
                return false
            }
            let key = app.bundleIdentifier ?? app.bundleURL?.standardizedFileURL.path ?? app.name
            guard !seenExtraKeys.contains(key) else { return false }
            seenExtraKeys.insert(key)
            return true
        }

        if !extraRunning.isEmpty {
            items.append(.separator(id: "sep:running"))
            for app in extraRunning {
                let key = app.bundleIdentifier ?? app.bundleURL?.standardizedFileURL.path ?? app.name
                items.append(
                    DockItem(
                        id: "running:\(key)",
                        kind: .application,
                        name: app.name,
                        bundleIdentifier: app.bundleIdentifier,
                        url: app.bundleURL,
                        isPinned: false,
                        isRunning: true,
                        isActive: app.isActive,
                        isHidden: app.isHidden
                    )
                )
            }
        }

        // 4. Trash pinned at bottom
        items.append(.separator(id: "sep:trash"))
        items.append(
            DockItem(
                id: "system:trash",
                kind: .trash,
                name: "Trash",
                isPinned: true,
                isRunning: false,
                isActive: false,
                isTrashFull: isTrashFull
            )
        )

        return items
    }
}
