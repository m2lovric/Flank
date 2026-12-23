import Foundation

public enum DockItemKind: String, Equatable, Sendable {
    case finder
    case application
    case separator
    case trash
}

public struct DockItem: Equatable, Identifiable, Sendable {
    public let id: String
    public let kind: DockItemKind
    public let name: String
    public let bundleIdentifier: String?
    public let url: URL?
    public let isPinned: Bool
    public let isRunning: Bool
    public let isActive: Bool
    public let isHidden: Bool
    public let isTrashFull: Bool

    public init(
        id: String,
        kind: DockItemKind,
        name: String,
        bundleIdentifier: String? = nil,
        url: URL? = nil,
        isPinned: Bool = false,
        isRunning: Bool = false,
        isActive: Bool = false,
        isHidden: Bool = false,
        isTrashFull: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.url = url
        self.isPinned = isPinned
        self.isRunning = isRunning
        self.isActive = isActive
        self.isHidden = isHidden
        self.isTrashFull = isTrashFull
    }

    public static func separator(id: String) -> DockItem {
        DockItem(id: id, kind: .separator, name: "")
    }
}

public struct RunningAppInfo: Equatable, Sendable {
    public let bundleIdentifier: String?
    public let name: String
    public let bundleURL: URL?
    public let isActive: Bool
    public let isHidden: Bool

    public init(
        bundleIdentifier: String?,
        name: String,
        bundleURL: URL?,
        isActive: Bool = false,
        isHidden: Bool = false
    ) {
        self.bundleIdentifier = bundleIdentifier
        self.name = name
        self.bundleURL = bundleURL
        self.isActive = isActive
        self.isHidden = isHidden
    }
}
