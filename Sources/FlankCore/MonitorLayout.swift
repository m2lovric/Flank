import CoreGraphics
import Foundation

public struct MonitorLayout: Equatable, Sendable {
    public let displays: [DisplayDescriptor]

    public init(displays: [DisplayDescriptor]) {
        self.displays = displays.sorted { lhs, rhs in
            if lhs.frame.minX != rhs.frame.minX {
                return lhs.frame.minX < rhs.frame.minX
            }
            if lhs.isPrimary != rhs.isPrimary {
                return lhs.isPrimary
            }
            return lhs.id < rhs.id
        }
    }

    public var isEmpty: Bool { displays.isEmpty }
    public var count: Int { displays.count }

    /// Leftmost display in global screen coordinates (smallest `minX`).
    /// Tie-breaks by primary display, then largest area, then display ID.
    public var leftmostDisplay: DisplayDescriptor? {
        displays.min { lhs, rhs in
            if lhs.frame.minX != rhs.frame.minX {
                return lhs.frame.minX < rhs.frame.minX
            }
            if lhs.isPrimary != rhs.isPrimary {
                return lhs.isPrimary
            }
            if lhs.area != rhs.area {
                return lhs.area > rhs.area
            }
            return lhs.id < rhs.id
        }
    }

    /// Rightmost display in global screen coordinates (largest `maxX`).
    /// Tie-breaks by primary display, then largest area, then display ID.
    public var rightmostDisplay: DisplayDescriptor? {
        displays.max { lhs, rhs in
            if lhs.frame.maxX != rhs.frame.maxX {
                return lhs.frame.maxX < rhs.frame.maxX
            }
            if lhs.isPrimary != rhs.isPrimary {
                return rhs.isPrimary
            }
            if lhs.area != rhs.area {
                return lhs.area < rhs.area
            }
            return lhs.id > rhs.id
        }
    }

    public func targetDisplay(for side: DockSide) -> DisplayDescriptor? {
        switch side {
        case .left: return leftmostDisplay
        case .right: return rightmostDisplay
        }
    }

    public var isSingleMonitor: Bool {
        displays.count == 1
    }

    /// Bounding box enclosing all connected displays.
    public var totalBounds: CGRect {
        guard let first = displays.first else { return .zero }
        return displays.dropFirst().reduce(first.frame) { acc, display in
            acc.union(display.frame)
        }
    }

    /// Maps a display's global Cocoa frame (bottom-left origin) into a SwiftUI-friendly
    /// canvas rectangle (top-left origin), preserving aspect ratio and centering.
    public func normalizedRect(for display: DisplayDescriptor, in canvasSize: CGSize, padding: CGFloat = 14) -> CGRect {
        let bounds = totalBounds
        guard bounds.width > 0, bounds.height > 0 else { return .zero }

        let availableWidth = max(1, canvasSize.width - padding * 2)
        let availableHeight = max(1, canvasSize.height - padding * 2)
        let scale = min(availableWidth / bounds.width, availableHeight / bounds.height)

        let drawnWidth = bounds.width * scale
        let drawnHeight = bounds.height * scale
        let offsetX = (canvasSize.width - drawnWidth) / 2
        let offsetY = (canvasSize.height - drawnHeight) / 2

        let x = offsetX + (display.frame.minX - bounds.minX) * scale
        // Flip Y from Cocoa (upward) to SwiftUI (downward)
        let y = offsetY + (bounds.maxY - display.frame.maxY) * scale
        let w = display.frame.width * scale
        let h = display.frame.height * scale

        return CGRect(x: x, y: y, width: w, height: h)
    }
}
