import FlankCore
import SwiftUI

struct MenuBarPopoverView: View {
    @ObservedObject var settings: FlankSettings
    let layout: MonitorLayout
    let launchAtLoginEnabled: Bool
    let launchAtLoginAvailable: Bool
    var launchAtLoginRequiresApproval: Bool = false
    var launchAtLoginError: String? = nil
    var onToggleLaunchAtLogin: (Bool) -> Void
    var onOpenLoginItemsSettings: () -> Void = {}
    var onRefreshDock: () -> Void
    var onQuit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(nsImage: MenuBarIconRenderer.renderTemplateIcon(
                        leftEnabled: settings.left.isEnabled,
                        rightEnabled: settings.right.isEnabled
                    ))
                    .renderingMode(.template)
                    .foregroundStyle(.primary)

                    Text("Flank")
                        .font(.system(size: 14, weight: .semibold))
                }

                Spacer()

                Text(displayCountLabel)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.07)))
            }

            // Interactive Monitor Illustration
            MonitorDiagramView(
                layout: layout,
                leftConfig: settings.left,
                rightConfig: settings.right,
                onToggleSide: { side in
                    settings.toggleEnabled(for: side)
                }
            )

            // Per-Side Dock Controls
            VStack(spacing: 8) {
                sideControlCard(
                    side: .left,
                    isEnabled: Binding(
                        get: { settings.left.isEnabled },
                        set: { settings.setEnabled($0, for: .left) }
                    ),
                    autoHide: Binding(
                        get: { settings.left.autoHide },
                        set: { settings.setAutoHide($0, for: .left) }
                    )
                )

                sideControlCard(
                    side: .right,
                    isEnabled: Binding(
                        get: { settings.right.isEnabled },
                        set: { settings.setEnabled($0, for: .right) }
                    ),
                    autoHide: Binding(
                        get: { settings.right.autoHide },
                        set: { settings.setAutoHide($0, for: .right) }
                    )
                )
            }

            Divider()
                .opacity(0.5)

            // Shared Preferences
            VStack(spacing: 10) {
                HStack {
                    Text("Icon Size")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Slider(
                        value: Binding(
                            get: { Double(settings.iconSize) },
                            set: { settings.iconSize = CGFloat($0) }
                        ),
                        in: Double(FlankSettings.iconSizeRange.lowerBound)...Double(FlankSettings.iconSizeRange.upperBound),
                        step: 2
                    )
                    .controlSize(.small)
                    Text("\(Int(settings.iconSize)) pt")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }

                HStack {
                    Text("Hover Delay")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Slider(
                        value: $settings.revealDelayMs,
                        in: FlankSettings.revealDelayRange,
                        step: 25
                    )
                    .controlSize(.small)
                    Text("\(Int(settings.revealDelayMs)) ms")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 44, alignment: .trailing)
                }

                HStack {
                    Text("Hover Magnification")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Toggle("", isOn: $settings.magnificationEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                }

                HStack {
                    Text("Launch at Login")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { launchAtLoginEnabled },
                        set: { onToggleLaunchAtLogin($0) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .disabled(!launchAtLoginAvailable)
                    .opacity(launchAtLoginAvailable ? 1.0 : 0.5)
                }

                if launchAtLoginRequiresApproval {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.orange)
                        Text("Approval needed in Login Items.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open") {
                            onOpenLoginItemsSettings()
                        }
                        .buttonStyle(.borderless)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.accentColor)
                    }
                } else if let launchAtLoginError, !launchAtLoginError.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.red)
                            .padding(.top, 1)
                        Text(launchAtLoginError)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Divider()
                .opacity(0.5)

            // Footer
            HStack {
                Button {
                    onRefreshDock()
                } label: {
                    Label("Sync Dock", systemImage: "arrow.triangle.2.circlepath")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)

                Spacer()

                Button("Quit Flank") {
                    onQuit()
                }
                .buttonStyle(.borderless)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(width: 316)
    }

    private var displayCountLabel: String {
        layout.count == 1 ? "1 Display" : "\(layout.count) Displays"
    }

    @ViewBuilder
    private func sideControlCard(
        side: DockSide,
        isEnabled: Binding<Bool>,
        autoHide: Binding<Bool>
    ) -> some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: side == .left ? "sidebar.left" : "sidebar.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isEnabled.wrappedValue ? Color.accentColor : Color.secondary)

                    Text(side.displayName)
                        .font(.system(size: 12.5, weight: .medium))
                }

                Spacer()

                Toggle("", isOn: isEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
            }

            Picker("", selection: autoHide) {
                Text("Auto-Hide").tag(true)
                Text("Fixed").tag(false)
            }
            .pickerStyle(.segmented)
            .controlSize(.small)
            .labelsHidden()
            .disabled(!isEnabled.wrappedValue)
            .opacity(isEnabled.wrappedValue ? 1.0 : 0.45)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.045))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                )
        )
    }
}
