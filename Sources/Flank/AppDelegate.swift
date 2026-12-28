import AppKit
import Combine
import FlankCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = FlankSettings()
    private let displayManager = DisplayManager()
    private let dockService = DockMonitorService()
    private let launchAtLoginService = LaunchAtLoginService()

    private var statusItem: NSStatusItem!
    private let popover = NSPopover()

    private var leftDockController: EdgeDockController!
    private var rightDockController: EdgeDockController!
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        leftDockController = EdgeDockController(side: .left, settings: settings, dockService: dockService)
        rightDockController = EdgeDockController(side: .right, settings: settings, dockService: dockService)

        setupStatusItem()
        setupPopover()
        bindState()
        refreshAll()
    }

    func applicationWillTerminate(_ notification: Notification) {
        leftDockController?.shutdown()
        rightDockController?.shutdown()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        updateStatusIcon()
        button.action = #selector(togglePopover(_:))
        button.target = self
        button.toolTip = "Flank — Dual & Triple Monitor Side Docks"
    }

    private func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        button.image = MenuBarIconRenderer.renderTemplateIcon(
            leftEnabled: settings.left.isEnabled,
            rightEnabled: settings.right.isEnabled
        )
        button.imagePosition = .imageOnly
    }

    private func setupPopover() {
        popover.behavior = .transient
        popover.animates = true
        updatePopoverContent()
    }

    private func updatePopoverContent() {
        let contentView = MenuBarPopoverView(
            settings: settings,
            layout: displayManager.layout,
            launchAtLoginEnabled: launchAtLoginService.isEnabled,
            launchAtLoginAvailable: launchAtLoginService.isAvailable,
            launchAtLoginRequiresApproval: launchAtLoginService.requiresApproval,
            launchAtLoginError: launchAtLoginService.lastError,
            onToggleLaunchAtLogin: { [weak self] enabled in
                self?.launchAtLoginService.setEnabled(enabled)
                self?.updatePopoverContent()
            },
            onOpenLoginItemsSettings: { [weak self] in
                self?.launchAtLoginService.openLoginItemsSettings()
            },
            onRefreshDock: { [weak self] in
                self?.dockService.reloadPinnedAndItems(force: true)
                self?.displayManager.refresh()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )
        popover.contentViewController = NSHostingController(rootView: contentView)
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            displayManager.refresh()
            launchAtLoginService.refresh()
            updatePopoverContent()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func bindState() {
        settings.$left
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.updateStatusIcon()
                self.leftDockController.update(layout: self.displayManager.layout)
            }
            .store(in: &cancellables)

        settings.$right
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.updateStatusIcon()
                self.rightDockController.update(layout: self.displayManager.layout)
            }
            .store(in: &cancellables)

        settings.$iconSize
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshDocks()
            }
            .store(in: &cancellables)

        settings.$magnificationEnabled
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshDocks()
            }
            .store(in: &cancellables)

        displayManager.$layout
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshAll()
            }
            .store(in: &cancellables)

        dockService.$items
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshDocks()
            }
            .store(in: &cancellables)
    }

    private func refreshAll() {
        updateStatusIcon()
        if popover.isShown {
            updatePopoverContent()
        }
        refreshDocks()
    }

    private func refreshDocks() {
        let layout = displayManager.layout
        leftDockController.update(layout: layout)
        rightDockController.update(layout: layout)
    }
}
