import Foundation

public struct PinnedDockApp: Equatable, Sendable {
    public let name: String
    public let url: URL
    public let bundleIdentifier: String?

    public init(name: String, url: URL, bundleIdentifier: String?) {
        self.name = name
        self.url = url
        self.bundleIdentifier = bundleIdentifier
    }
}

public enum DockPlistParser {
    public static var defaultPlistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Preferences/com.apple.dock.plist")
    }

    /// Parses `persistent-apps` from macOS's `com.apple.dock.plist` data.
    /// Set `validateExists` to `false` in unit tests using synthetic app paths.
    public static func parse(data: Data, validateExists: Bool = true) -> [PinnedDockApp] {
        guard
            let root = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
            let persistentApps = root["persistent-apps"] as? [[String: Any]]
        else {
            return []
        }

        var result: [PinnedDockApp] = []
        var seenPaths = Set<String>()

        for entry in persistentApps {
            guard
                let tileData = entry["tile-data"] as? [String: Any],
                let fileData = tileData["file-data"] as? [String: Any],
                let rawURLString = fileData["_CFURLString"] as? String,
                let resolvedURL = resolveAppURL(from: rawURLString)
            else {
                continue
            }

            let standardizedPath = resolvedURL.standardizedFileURL.path
            guard !seenPaths.contains(standardizedPath) else { continue }

            if validateExists && !FileManager.default.fileExists(atPath: standardizedPath) {
                continue
            }

            let label = (tileData["file-label"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let fallbackName = resolvedURL.deletingPathExtension().lastPathComponent
            let name = (label?.isEmpty == false) ? label! : fallbackName
            let bundleID = (tileData["bundle-identifier"] as? String)
                ?? Bundle(url: resolvedURL)?.bundleIdentifier

            seenPaths.insert(standardizedPath)
            result.append(PinnedDockApp(name: name, url: resolvedURL, bundleIdentifier: bundleID))
        }

        return result
    }

    public static func loadPinnedApps(from plistURL: URL = defaultPlistURL, validateExists: Bool = true) -> [PinnedDockApp] {
        guard let data = try? Data(contentsOf: plistURL) else {
            return []
        }
        return parse(data: data, validateExists: validateExists)
    }

    static func resolveAppURL(from rawString: String) -> URL? {
        if let url = URL(string: rawString), url.isFileURL {
            return url
        }
        if rawString.hasPrefix("/") {
            return URL(fileURLWithPath: rawString)
        }
        if let encoded = rawString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let url = URL(string: encoded), url.isFileURL {
            return url
        }
        return nil
    }
}
