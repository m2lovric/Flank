import FlankCore
import SwiftUI

struct DockContentView: View {
    let side: DockSide
    let items: [DockItem]
    let metrics: DockPanelMetrics
    let magnificationEnabled: Bool
    @ObservedObject var dockService: DockMonitorService
    var onMenuStateChanged: (Bool) -> Void

    @State private var hoveredIndex: Int?

    var body: some View {
        HStack(spacing: 0) {
            if side == .right {
                Spacer(minLength: metrics.tooltipGutter)
            } else {
                Spacer().frame(width: metrics.edgeInset)
            }

            pillContainer

            if side == .left {
                Spacer(minLength: metrics.tooltipGutter)
            } else {
                Spacer().frame(width: metrics.edgeInset)
            }
        }
        .padding(.vertical, metrics.verticalOverflowPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var pillContainer: some View {
        let content = VStack(spacing: metrics.itemSpacing) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if item.kind == .separator {
                    Rectangle()
                        .fill(Color.primary.opacity(0.18))
                        .frame(width: metrics.effectiveIconSize * 0.62, height: 1)
                        .padding(.vertical, (metrics.separatorHeight - 1) / 2)
                } else {
                    DockItemView(
                        item: item,
                        icon: dockService.icon(for: item),
                        side: side,
                        iconSize: metrics.effectiveIconSize,
                        scale: magnificationScale(for: index),
                        isHovered: hoveredIndex == index,
                        onActivate: { dockService.activateOrLaunch(item) },
                        onHide: { dockService.hide(item) },
                        onQuit: { dockService.quit(item) },
                        onRevealInFinder: { dockService.revealInFinder(item) },
                        onMenuStateChanged: onMenuStateChanged
                    )
                    .onHover { hovering in
                        withAnimation(.easeOut(duration: 0.14)) {
                            if hovering {
                                hoveredIndex = index
                            } else if hoveredIndex == index {
                                hoveredIndex = nil
                            }
                        }
                    }
                }
            }
        }
        .padding(metrics.dockPadding)
        .frame(width: metrics.contentWidth)

        return Group {
            if metrics.needsScrolling {
                ScrollView(.vertical, showsIndicators: false) {
                    content
                }
                .frame(width: metrics.contentWidth, height: metrics.contentHeight)
            } else {
                content
                    .frame(width: metrics.contentWidth, height: metrics.contentHeight)
            }
        }
        .background(
            ZStack {
                GlassBackground(material: .hudWindow, cornerRadius: 18)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.28),
                                Color.primary.opacity(0.10)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.75
                    )
            }
        )
        .shadow(color: Color.black.opacity(0.26), radius: 14, x: side == .left ? 4 : -4, y: 4)
        .onHover { hovering in
            if !hovering {
                hoveredIndex = nil
            }
        }
    }

    private func magnificationScale(for index: Int) -> CGFloat {
        guard magnificationEnabled, let hoveredIndex else { return 1.0 }
        let distance = abs(index - hoveredIndex)
        switch distance {
        case 0: return 1.24
        case 1: return 1.11
        case 2: return 1.04
        default: return 1.0
        }
    }
}
