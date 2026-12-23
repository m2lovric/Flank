import AppKit
import FlankCore
import SwiftUI

struct DockItemView: View {
    let item: DockItem
    let icon: NSImage
    let side: DockSide
    let iconSize: CGFloat
    let scale: CGFloat
    let isHovered: Bool
    var onActivate: () -> Void
    var onHide: () -> Void
    var onQuit: () -> Void
    var onRevealInFinder: () -> Void
    var onMenuStateChanged: (Bool) -> Void

    @State private var isPressed = false

    var body: some View {
        let effectiveScale = isPressed ? max(0.92, scale * 0.92) : scale
        let dotSize: CGFloat = item.isActive ? 5.0 : 4.0

        ZStack(alignment: side == .left ? .leading : .trailing) {
            // Icon + outer running dot
            HStack(spacing: 3) {
                if side == .left {
                    runningDot(size: dotSize)
                }

                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
                    .opacity(item.isHidden ? 0.55 : 1.0)
                    .scaleEffect(effectiveScale)
                    .animation(.spring(response: 0.22, dampingFraction: 0.68), value: effectiveScale)
                    .shadow(
                        color: Color.black.opacity(isHovered ? 0.32 : 0.16),
                        radius: isHovered ? 6 : 2,
                        x: 0,
                        y: isHovered ? 3 : 1
                    )

                if side == .right {
                    runningDot(size: dotSize)
                }
            }
            .contentShape(Rectangle())
            .overlay(
                RightClickOverlay(
                    onLeftClick: {
                        withAnimation(.easeInOut(duration: 0.08)) {
                            isPressed = true
                        }
                        onActivate()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
                                isPressed = false
                            }
                        }
                    },
                    menuBuilder: { buildContextMenu() },
                    onMenuStateChanged: onMenuStateChanged
                )
            )
            .overlay(alignment: side == .left ? .leading : .trailing) {
                if isHovered && !item.name.isEmpty {
                    tooltipPill
                        .offset(x: side == .left ? (iconSize + 22) : -(iconSize + 22))
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(height: iconSize)
        .zIndex(isHovered ? 10 : (scale > 1.01 ? 5 : 0))
    }

    @ViewBuilder
    private func runningDot(size: CGFloat) -> some View {
        Circle()
            .fill(item.isActive ? Color.primary : Color.primary.opacity(0.65))
            .frame(width: size, height: size)
            .opacity(item.isRunning ? 1.0 : 0.0)
            .animation(.easeInOut(duration: 0.15), value: item.isRunning)
    }

    private var tooltipPill: some View {
        Text(item.name)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(.primary)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                ZStack {
                    GlassBackground(material: .popover, cornerRadius: 8)
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.6)
                }
            )
            .shadow(color: Color.black.opacity(0.18), radius: 5, x: 0, y: 2)
            .fixedSize()
    }

    private func buildContextMenu() -> NSMenu {
        let menu = NSMenu(title: item.name)
        let titleItem = NSMenuItem(title: item.name, action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)
        menu.addItem(.separator())

        if item.kind == .trash {
            let openItem = NSMenuItem(title: "Open Trash", action: #selector(MenuActionTarget.trigger), keyEquivalent: "")
            let target = MenuActionTarget { onActivate() }
            openItem.target = target
            openItem.representedObject = target
            menu.addItem(openItem)
            return menu
        }

        let openTitle = item.isRunning ? "Show" : "Open"
        let openItem = NSMenuItem(title: openTitle, action: #selector(MenuActionTarget.trigger), keyEquivalent: "")
        let openTarget = MenuActionTarget { onActivate() }
        openItem.target = openTarget
        openItem.representedObject = openTarget
        menu.addItem(openItem)

        if item.url != nil {
            let revealItem = NSMenuItem(title: "Show in Finder", action: #selector(MenuActionTarget.trigger), keyEquivalent: "")
            let revealTarget = MenuActionTarget { onRevealInFinder() }
            revealItem.target = revealTarget
            revealItem.representedObject = revealTarget
            menu.addItem(revealItem)
        }

        if item.isRunning && item.kind == .application {
            menu.addItem(.separator())

            let hideItem = NSMenuItem(title: "Hide", action: #selector(MenuActionTarget.trigger), keyEquivalent: "")
            let hideTarget = MenuActionTarget { onHide() }
            hideItem.target = hideTarget
            hideItem.representedObject = hideTarget
            menu.addItem(hideItem)

            let quitItem = NSMenuItem(title: "Quit", action: #selector(MenuActionTarget.trigger), keyEquivalent: "")
            let quitTarget = MenuActionTarget { onQuit() }
            quitItem.target = quitTarget
            quitItem.representedObject = quitTarget
            menu.addItem(quitItem)
        }

        return menu
    }
}

private final class MenuActionTarget: NSObject {
    private let handler: () -> Void
    init(_ handler: @escaping () -> Void) {
        self.handler = handler
    }
    @objc func trigger() {
        handler()
    }
}

/// Transparent AppKit click overlay enabling crisp left-click actions and native
/// `NSMenu` right-click menus with reliable open/close callbacks on non-activating panels.
private struct RightClickOverlay: NSViewRepresentable {
    var onLeftClick: () -> Void
    var menuBuilder: () -> NSMenu
    var onMenuStateChanged: (Bool) -> Void

    func makeNSView(context: Context) -> ClickCaptureView {
        let view = ClickCaptureView()
        view.onLeftClick = onLeftClick
        view.menuBuilder = menuBuilder
        view.onMenuStateChanged = onMenuStateChanged
        return view
    }

    func updateNSView(_ nsView: ClickCaptureView, context: Context) {
        nsView.onLeftClick = onLeftClick
        nsView.menuBuilder = menuBuilder
        nsView.onMenuStateChanged = onMenuStateChanged
    }
}

private final class ClickCaptureView: NSView, NSMenuDelegate {
    var onLeftClick: (() -> Void)?
    var menuBuilder: (() -> NSMenu)?
    var onMenuStateChanged: ((Bool) -> Void)?

    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard bounds.contains(point) else { return }
        onLeftClick?()
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let menu = menuBuilder?() else { return }
        menu.delegate = self
        onMenuStateChanged?(true)
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    func menuDidClose(_ menu: NSMenu) {
        onMenuStateChanged?(false)
    }
}
