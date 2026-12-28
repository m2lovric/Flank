import AppKit
import Combine
import FlankCore
import SwiftUI

@MainActor
final class EdgeDockController {
    let side: DockSide

    private let settings: FlankSettings
    private let dockService: DockMonitorService

    private let dockPanel: NonActivatingPanel
    private let containerView: PillHitTestContainerView
    private var hostingView: NSHostingView<DockContentView>?

    private let triggerPanel: NonActivatingPanel
    private let triggerView: EdgeTriggerView

    private var geometry: DockPanelGeometry?
    private var isRevealed = false
    private var isHoveringTrigger = false
    private var isHoveringPill = false
    private var isContextMenuOpen = false

    private var revealTimer: Timer?
    private var hideTimer: Timer?
    private var globalMouseMonitor: Any?

    init(side: DockSide, settings: FlankSettings, dockService: DockMonitorService) {
        self.side = side
        self.settings = settings
        self.dockService = dockService

        dockPanel = NonActivatingPanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), level: .floating)
        containerView = PillHitTestContainerView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        dockPanel.contentView = containerView

        triggerPanel = NonActivatingPanel(contentRect: NSRect(x: 0, y: 0, width: 4, height: 400), level: NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1))
        triggerView = EdgeTriggerView(frame: NSRect(x: 0, y: 0, width: 4, height: 400))
        triggerPanel.contentView = triggerView

        wireCallbacks()
    }

    deinit {
        revealTimer?.invalidate()
        hideTimer?.invalidate()
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
        }
    }

    func update(layout: MonitorLayout) {
        let config = settings.configuration(for: side)
        guard config.isEnabled, let display = layout.targetDisplay(for: side) else {
            hideCompletely()
            return
        }

        let items = dockService.items
        let newGeometry = DockPanelPositioner.computeGeometry(
            for: side,
            display: display,
            items: items,
            preferredIconSize: settings.iconSize
        )
        geometry = newGeometry

        updateHostingView(with: newGeometry, items: items)

        if triggerPanel.frame != newGeometry.triggerFrame {
            triggerPanel.setFrame(newGeometry.triggerFrame, display: true)
        }

        if config.autoHide {
            triggerPanel.orderFrontRegardless()
            if isRevealed {
                dockPanel.setFrame(newGeometry.visibleFrame, display: true)
                dockPanel.orderFrontRegardless()
                startGlobalMouseMonitor()
            } else {
                // Keep hidden panel ordered out at rest so WindowServer doesn't composite it
                dockPanel.setFrame(newGeometry.hiddenFrame, display: false)
                dockPanel.orderOut(nil)
                stopGlobalMouseMonitor()
            }
        } else {
            // Fixed mode: always visible, trigger panel not needed
            cancelTimers()
            stopGlobalMouseMonitor()
            triggerPanel.orderOut(nil)
            isRevealed = true
            dockPanel.setFrame(newGeometry.visibleFrame, display: true)
            dockPanel.orderFrontRegardless()
        }
    }

    func shutdown() {
        hideCompletely()
    }

    // MARK: - Private Wiring

    private func wireCallbacks() {
        triggerView.onEnter = { [weak self] in
            Task { @MainActor in
                self?.handleTriggerEntered()
            }
        }
        triggerView.onExit = { [weak self] in
            Task { @MainActor in
                self?.handleTriggerExited()
            }
        }
        containerView.onMouseEnteredPill = { [weak self] in
            Task { @MainActor in
                self?.handlePillEntered()
            }
        }
        containerView.onMouseExitedPill = { [weak self] in
            Task { @MainActor in
                self?.handlePillExited()
            }
        }
    }

    private func updateHostingView(with geometry: DockPanelGeometry, items: [DockItem]) {
        let rootView = DockContentView(
            side: side,
            items: items,
            metrics: geometry.metrics,
            magnificationEnabled: settings.magnificationEnabled,
            dockService: dockService,
            onMenuStateChanged: { [weak self] open in
                Task { @MainActor in
                    self?.handleMenuStateChanged(open)
                }
            }
        )

        let windowSize = geometry.visibleFrame.size
        containerView.frame = NSRect(origin: .zero, size: windowSize)
        containerView.updateInteractiveRect(geometry.pillRectInWindow)

        if let hostingView {
            hostingView.rootView = rootView
            hostingView.frame = NSRect(origin: .zero, size: windowSize)
        } else {
            let newHosting = NSHostingView(rootView: rootView)
            newHosting.frame = NSRect(origin: .zero, size: windowSize)
            newHosting.autoresizingMask = [.width, .height]
            containerView.addSubview(newHosting)
            hostingView = newHosting
        }
    }

    private func hideCompletely() {
        cancelTimers()
        stopGlobalMouseMonitor()
        isRevealed = false
        isHoveringPill = false
        isHoveringTrigger = false
        isContextMenuOpen = false
        dockPanel.orderOut(nil)
        triggerPanel.orderOut(nil)
    }

    // MARK: - Hover & Auto-Hide State Machine

    private func handleTriggerEntered() {
        guard settings.configuration(for: side).isEnabled,
              settings.configuration(for: side).autoHide else { return }
        isHoveringTrigger = true
        hideTimer?.invalidate()
        hideTimer = nil

        if isRevealed { return }

        let delay = settings.revealDelayMs / 1000.0
        if delay <= 0.005 {
            revealAnimated()
        } else {
            revealTimer?.invalidate()
            revealTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.isHoveringTrigger else { return }
                    self.revealAnimated()
                }
            }
        }
    }

    private func handleTriggerExited() {
        isHoveringTrigger = false
        revealTimer?.invalidate()
        revealTimer = nil
        scheduleHideIfAppropriate()
    }

    private func handlePillEntered() {
        isHoveringPill = true
        hideTimer?.invalidate()
        hideTimer = nil
    }

    private func handlePillExited() {
        isHoveringPill = false
        scheduleHideIfAppropriate()
    }

    private func handleMenuStateChanged(_ open: Bool) {
        isContextMenuOpen = open
        if open {
            hideTimer?.invalidate()
            hideTimer = nil
        } else {
            scheduleHideIfAppropriate()
        }
    }

    private func revealAnimated() {
        guard let geometry, settings.configuration(for: side).isEnabled else { return }
        cancelTimers()
        if !dockPanel.isVisible {
            dockPanel.setFrame(geometry.hiddenFrame, display: false)
        }
        isRevealed = true
        dockPanel.orderFrontRegardless()
        startGlobalMouseMonitor()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            dockPanel.animator().setFrame(geometry.visibleFrame, display: true)
        }
    }

    private func scheduleHideIfAppropriate() {
        guard settings.configuration(for: side).autoHide,
              isRevealed,
              !isContextMenuOpen,
              !isHoveringPill,
              !isHoveringTrigger else { return }

        hideTimer?.invalidate()
        let grace = settings.hideGraceDelayMs / 1000.0
        hideTimer = Timer.scheduledTimer(withTimeInterval: grace, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.isCursorInsideActiveZone() || self.isContextMenuOpen {
                    return
                }
                self.hideAnimated()
            }
        }
    }

    private func hideAnimated() {
        guard let geometry, settings.configuration(for: side).autoHide else { return }
        isRevealed = false
        stopGlobalMouseMonitor()

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.16
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            dockPanel.animator().setFrame(geometry.hiddenFrame, display: true)
        }, completionHandler: { [weak self] in
            Self.runOnMainActor {
                guard let self,
                      !self.isRevealed,
                      self.settings.configuration(for: self.side).autoHide else { return }
                self.dockPanel.orderOut(nil)
            }
        })
    }

    private func isCursorInsideActiveZone() -> Bool {
        guard let geometry else { return false }
        let mouse = NSEvent.mouseLocation
        let pillScreenRect = geometry.pillRectInWindow.offsetBy(
            dx: geometry.visibleFrame.minX,
            dy: geometry.visibleFrame.minY
        )
        let expandedPill = pillScreenRect.insetBy(dx: -20, dy: -16)
        let expandedTrigger = geometry.triggerFrame.insetBy(dx: -6, dy: 0)
        return expandedPill.contains(mouse) || expandedTrigger.contains(mouse)
    }

    private func startGlobalMouseMonitor() {
        guard globalMouseMonitor == nil else { return }
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] _ in
            Self.runOnMainActor {
                guard let self, self.isRevealed, self.settings.configuration(for: self.side).autoHide else { return }
                if self.isCursorInsideActiveZone() {
                    self.hideTimer?.invalidate()
                    self.hideTimer = nil
                } else {
                    self.isHoveringPill = false
                    self.isHoveringTrigger = false
                    self.scheduleHideIfAppropriate()
                }
            }
        }
    }

    private nonisolated static func runOnMainActor(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(work)
        } else {
            Task { @MainActor in
                work()
            }
        }
    }

    private func stopGlobalMouseMonitor() {
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
            self.globalMouseMonitor = nil
        }
    }

    private func cancelTimers() {
        revealTimer?.invalidate()
        revealTimer = nil
        hideTimer?.invalidate()
        hideTimer = nil
    }
}
