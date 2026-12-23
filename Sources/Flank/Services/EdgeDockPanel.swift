import AppKit
import CoreGraphics

/// Borderless, non-activating floating panel used for both the edge dock window
/// and the thin auto-hide edge trigger strip.
final class NonActivatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(contentRect: NSRect, level: NSWindow.Level = .floating) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        self.level = level
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
    }
}

/// Container view that restricts mouse hit-testing strictly to the dock pill rectangle
/// so the transparent tooltip gutter never blocks clicks on windows behind the panel.
final class PillHitTestContainerView: NSView {
    var interactiveRect: NSRect = .zero
    var onMouseEnteredPill: (() -> Void)?
    var onMouseExitedPill: (() -> Void)?

    private var trackingArea: NSTrackingArea?

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard interactiveRect.contains(point) else {
            return nil
        }
        return super.hitTest(point)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(
            rect: interactiveRect,
            options: [.mouseEnteredAndExited, .activeAlways],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    func updateInteractiveRect(_ rect: NSRect) {
        interactiveRect = rect
        updateTrackingAreas()
    }

    override func mouseEntered(with event: NSEvent) {
        onMouseEnteredPill?()
    }

    override func mouseExited(with event: NSEvent) {
        onMouseExitedPill?()
    }
}

/// Nearly invisible vertical strip hugging the outer edge of the target monitor.
/// Receives reliable AppKit `mouseEntered` events with zero Accessibility permissions required.
final class EdgeTriggerView: NSView {
    var onEnter: (() -> Void)?
    var onExit: (() -> Void)?

    private var trackingArea: NSTrackingArea?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        // Tiny non-zero alpha guarantees AppKit hit-testing stays active.
        layer?.backgroundColor = NSColor.white.withAlphaComponent(0.001).cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        onEnter?()
    }

    override func mouseExited(with event: NSEvent) {
        onExit?()
    }
}
