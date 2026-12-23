import CoreGraphics
import Foundation

public struct DockPanelMetrics: Equatable, Sendable {
    public let effectiveIconSize: CGFloat
    public let itemSpacing: CGFloat
    public let dockPadding: CGFloat
    public let separatorHeight: CGFloat
    public let contentWidth: CGFloat
    public let contentHeight: CGFloat
    public let needsScrolling: Bool
    /// Extra horizontal room reserved on the inward side for floating tooltip labels & magnification.
    public let tooltipGutter: CGFloat
    /// Extra vertical room reserved at top and bottom so magnification never clips.
    public let verticalOverflowPadding: CGFloat
    public let edgeInset: CGFloat

    public init(
        effectiveIconSize: CGFloat,
        itemSpacing: CGFloat,
        dockPadding: CGFloat,
        separatorHeight: CGFloat,
        contentWidth: CGFloat,
        contentHeight: CGFloat,
        needsScrolling: Bool,
        tooltipGutter: CGFloat,
        verticalOverflowPadding: CGFloat,
        edgeInset: CGFloat
    ) {
        self.effectiveIconSize = effectiveIconSize
        self.itemSpacing = itemSpacing
        self.dockPadding = dockPadding
        self.separatorHeight = separatorHeight
        self.contentWidth = contentWidth
        self.contentHeight = contentHeight
        self.needsScrolling = needsScrolling
        self.tooltipGutter = tooltipGutter
        self.verticalOverflowPadding = verticalOverflowPadding
        self.edgeInset = edgeInset
    }
}

public struct DockPanelGeometry: Equatable, Sendable {
    public let side: DockSide
    public let metrics: DockPanelMetrics
    public let visibleFrame: CGRect
    public let hiddenFrame: CGRect
    public let triggerFrame: CGRect
    /// The rect of the visible pill inside the panel window's local coordinates (origin bottom-left).
    public let pillRectInWindow: CGRect
}

public enum DockPanelPositioner {
    public static let minIconSize: CGFloat = 24
    public static let edgeInset: CGFloat = 6
    public static let triggerWidth: CGFloat = 4
    public static let triggerCornerBuffer: CGFloat = 18
    public static let verticalScreenMargin: CGFloat = 16
    public static let tooltipGutter: CGFloat = 148
    public static let verticalOverflowPadding: CGFloat = 18

    public static func computeGeometry(
        for side: DockSide,
        display: DisplayDescriptor,
        items: [DockItem],
        preferredIconSize: CGFloat
    ) -> DockPanelGeometry {
        let screenVisible = display.visibleFrame
        let maxAvailableHeight = max(120, screenVisible.height - verticalScreenMargin * 2 - verticalOverflowPadding * 2)

        let iconCount = items.filter { $0.kind != .separator }.count
        let separatorCount = items.filter { $0.kind == .separator }.count

        let itemSpacing = max(3, round(preferredIconSize * 0.11))
        let dockPadding: CGFloat = 8
        let separatorHeight: CGFloat = 10

        func heightFor(iconSize: CGFloat, spacing: CGFloat) -> CGFloat {
            let iconsH = CGFloat(iconCount) * iconSize
            let sepsH = CGFloat(separatorCount) * separatorHeight
            let gapsCount = max(0, items.count - 1)
            let gapsH = CGFloat(gapsCount) * spacing
            return dockPadding * 2 + iconsH + sepsH + gapsH
        }

        var effectiveIconSize = max(minIconSize, preferredIconSize)
        var effectiveSpacing = itemSpacing
        var rawHeight = heightFor(iconSize: effectiveIconSize, spacing: effectiveSpacing)
        var needsScrolling = false

        if rawHeight > maxAvailableHeight && iconCount > 0 {
            effectiveSpacing = max(2, itemSpacing * 0.65)
            let fixedOverhead = dockPadding * 2
                + CGFloat(separatorCount) * separatorHeight
                + CGFloat(max(0, items.count - 1)) * effectiveSpacing
            let fitted = floor((maxAvailableHeight - fixedOverhead) / CGFloat(iconCount))
            if fitted >= minIconSize {
                effectiveIconSize = fitted
                rawHeight = heightFor(iconSize: effectiveIconSize, spacing: effectiveSpacing)
            } else {
                effectiveIconSize = minIconSize
                rawHeight = maxAvailableHeight
                needsScrolling = true
            }
        }

        let contentWidth = effectiveIconSize + dockPadding * 2 + 6 // extra room for running dot on outer side
        let contentHeight = max(effectiveIconSize + dockPadding * 2, rawHeight)

        let windowWidth = contentWidth + edgeInset + tooltipGutter
        let windowHeight = contentHeight + verticalOverflowPadding * 2
        let centerY = screenVisible.midY
        var windowY = round(centerY - windowHeight / 2)
        windowY = max(screenVisible.minY, min(windowY, screenVisible.maxY - windowHeight))

        let visibleX: CGFloat
        let hiddenX: CGFloat
        let pillXInWindow: CGFloat
        let triggerX: CGFloat

        let slideDistance = contentWidth + edgeInset + 10

        switch side {
        case .left:
            visibleX = display.frame.minX
            hiddenX = display.frame.minX - slideDistance
            pillXInWindow = edgeInset
            triggerX = display.frame.minX
        case .right:
            visibleX = display.frame.maxX - windowWidth
            hiddenX = display.frame.maxX - windowWidth + slideDistance
            pillXInWindow = tooltipGutter
            triggerX = display.frame.maxX - triggerWidth
        }

        let visibleFrame = CGRect(x: visibleX, y: windowY, width: windowWidth, height: windowHeight)
        let hiddenFrame = CGRect(x: hiddenX, y: windowY, width: windowWidth, height: windowHeight)
        let pillRect = CGRect(x: pillXInWindow, y: verticalOverflowPadding, width: contentWidth, height: contentHeight)

        let triggerHeight = max(40, screenVisible.height - triggerCornerBuffer * 2)
        let triggerY = screenVisible.minY + triggerCornerBuffer
        let triggerFrame = CGRect(x: triggerX, y: triggerY, width: triggerWidth, height: triggerHeight)

        let metrics = DockPanelMetrics(
            effectiveIconSize: effectiveIconSize,
            itemSpacing: effectiveSpacing,
            dockPadding: dockPadding,
            separatorHeight: separatorHeight,
            contentWidth: contentWidth,
            contentHeight: contentHeight,
            needsScrolling: needsScrolling,
            tooltipGutter: tooltipGutter,
            verticalOverflowPadding: verticalOverflowPadding,
            edgeInset: edgeInset
        )

        return DockPanelGeometry(
            side: side,
            metrics: metrics,
            visibleFrame: visibleFrame,
            hiddenFrame: hiddenFrame,
            triggerFrame: triggerFrame,
            pillRectInWindow: pillRect
        )
    }
}
