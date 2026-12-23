import CoreGraphics
import Foundation

public enum DockSide: String, CaseIterable, Codable, Sendable, Identifiable {
    case left
    case right

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .left: return "Left Dock"
        case .right: return "Right Dock"
        }
    }

    public var shortLabel: String {
        switch self {
        case .left: return "Left"
        case .right: return "Right"
        }
    }
}

public struct DisplayDescriptor: Equatable, Identifiable, Sendable {
    public let id: UInt32
    public let name: String
    public let frame: CGRect
    public let visibleFrame: CGRect
    public let isPrimary: Bool
    public let backingScaleFactor: CGFloat

    public init(
        id: UInt32,
        name: String,
        frame: CGRect,
        visibleFrame: CGRect? = nil,
        isPrimary: Bool = false,
        backingScaleFactor: CGFloat = 2.0
    ) {
        self.id = id
        self.name = name
        self.frame = frame
        self.visibleFrame = visibleFrame ?? frame
        self.isPrimary = isPrimary
        self.backingScaleFactor = backingScaleFactor
    }

    public var area: CGFloat {
        frame.width * frame.height
    }

    public var resolutionLabel: String {
        "\(Int(frame.width))×\(Int(frame.height))"
    }
}
