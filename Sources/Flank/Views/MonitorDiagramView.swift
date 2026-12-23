import FlankCore
import SwiftUI

struct MonitorDiagramView: View {
    let layout: MonitorLayout
    let leftConfig: SideConfiguration
    let rightConfig: SideConfiguration
    var onToggleSide: (DockSide) -> Void

    @State private var hoveredSide: DockSide?
    @State private var hoveredDisplayID: UInt32?

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.primary.opacity(0.055),
                                Color.primary.opacity(0.025)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.09), lineWidth: 1)
                    )

                GeometryReader { proxy in
                    let canvasSize = proxy.size
                    let leftmostID = layout.leftmostDisplay?.id
                    let rightmostID = layout.rightmostDisplay?.id

                    ZStack {
                        ForEach(layout.displays) { display in
                            let rect = layout.normalizedRect(for: display, in: canvasSize, padding: 18)
                            monitorTile(
                                display: display,
                                rect: rect,
                                showLeftDock: display.id == leftmostID,
                                showRightDock: display.id == rightmostID
                            )
                        }
                    }
                    .frame(width: canvasSize.width, height: canvasSize.height)
                }
            }
            .frame(height: 112)

            // Subtle status caption below the diagram
            HStack(spacing: 6) {
                if let hoveredID = hoveredDisplayID,
                   let hovered = layout.displays.first(where: { $0.id == hoveredID }) {
                    Text("\(hovered.name) · \(hovered.resolutionLabel)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else if layout.isSingleMonitor {
                    Text("Single display detected — both docks flank it")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                } else {
                    Text("Click the left or right dock edge to toggle")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 14)
        }
    }

    @ViewBuilder
    private func monitorTile(
        display: DisplayDescriptor,
        rect: CGRect,
        showLeftDock: Bool,
        showRightDock: Bool
    ) -> some View {
        let isHovered = hoveredDisplayID == display.id
        let cornerRadius = max(4, min(8, rect.height * 0.12))

        ZStack {
            // Monitor body
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(nsColor: .controlBackgroundColor).opacity(isHovered ? 0.96 : 0.86),
                            Color(nsColor: .underPageBackgroundColor).opacity(0.92)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            display.isPrimary
                                ? Color.accentColor.opacity(0.55)
                                : Color.primary.opacity(isHovered ? 0.35 : 0.22),
                            lineWidth: display.isPrimary ? 1.4 : 1.0
                        )
                )
                .shadow(color: Color.black.opacity(0.14), radius: 4, x: 0, y: 2)

            // Subtle menu bar strip along top of each monitor
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                    .frame(height: max(3, rect.height * 0.08))
                    .padding(.horizontal, 2)
                    .padding(.top, 2)
                Spacer(minLength: 0)
            }

            // Center label (compact display number + primary dot)
            VStack(spacing: 2) {
                if display.isPrimary {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 4.5, height: 4.5)
                }
                Text(shortDisplayName(display))
                    .font(.system(size: max(8, min(10, rect.height * 0.16)), weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
            }

            // Far-left interactive dock bar
            if showLeftDock {
                HStack(spacing: 0) {
                    dockEdgeButton(side: .left, config: leftConfig, monitorHeight: rect.height)
                        .padding(.leading, 3.5)
                    Spacer(minLength: 0)
                }
            }

            // Far-right interactive dock bar
            if showRightDock {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    dockEdgeButton(side: .right, config: rightConfig, monitorHeight: rect.height)
                        .padding(.trailing, 3.5)
                }
            }
        }
        .frame(width: max(28, rect.width), height: max(22, rect.height))
        .position(x: rect.midX, y: rect.midY)
        .onHover { hovering in
            hoveredDisplayID = hovering ? display.id : (hoveredDisplayID == display.id ? nil : hoveredDisplayID)
        }
    }

    @ViewBuilder
    private func dockEdgeButton(side: DockSide, config: SideConfiguration, monitorHeight: CGFloat) -> some View {
        let isHovered = hoveredSide == side
        let barHeight = max(16, monitorHeight * 0.60)
        let barWidth: CGFloat = isHovered ? 7.5 : 6.0

        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                onToggleSide(side)
            }
        } label: {
            ZStack {
                if config.isEnabled {
                    Capsule(style: .continuous)
                        .fill(config.autoHide ? Color.accentColor.opacity(0.68) : Color.accentColor)
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    Color.white.opacity(config.autoHide ? 0.55 : 0.35),
                                    style: StrokeStyle(
                                        lineWidth: config.autoHide ? 0.9 : 0.6,
                                        dash: config.autoHide ? [2.2, 1.8] : []
                                    )
                                )
                        )
                        .shadow(color: Color.accentColor.opacity(isHovered ? 0.65 : 0.38), radius: isHovered ? 5 : 2.5)
                } else {
                    Capsule(style: .continuous)
                        .fill(Color.primary.opacity(isHovered ? 0.14 : 0.05))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    Color.primary.opacity(isHovered ? 0.42 : 0.22),
                                    style: StrokeStyle(lineWidth: 0.8, dash: [2, 2])
                                )
                        )
                }
            }
            .frame(width: barWidth, height: barHeight)
            .padding(.horizontal, 4)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("\(side.displayName): \(statusLabel(config)) (click to toggle)")
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                hoveredSide = hovering ? side : (hoveredSide == side ? nil : hoveredSide)
            }
        }
    }

    private func shortDisplayName(_ display: DisplayDescriptor) -> String {
        let trimmed = display.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count <= 10 {
            return trimmed
        }
        if let firstWord = trimmed.split(separator: " ").first {
            return String(firstWord)
        }
        return String(trimmed.prefix(9)) + "…"
    }

    private func statusLabel(_ config: SideConfiguration) -> String {
        guard config.isEnabled else { return "Off" }
        return config.autoHide ? "Auto-Hide" : "Fixed"
    }
}
