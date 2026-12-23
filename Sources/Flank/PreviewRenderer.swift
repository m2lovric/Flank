import AppKit
import FlankCore
import Foundation
import SwiftUI

@MainActor
enum PreviewRenderer {
    /// Writes a valid PNG-backed `.icns` file directly without relying on `iconutil`.
    static func renderAppICNS(to filePath: String) throws {
        let chunks: [(String, Int)] = [
            ("icp4", 16),
            ("ic11", 32),
            ("icp5", 32),
            ("ic12", 64),
            ("ic07", 128),
            ("ic13", 256),
            ("ic08", 256),
            ("ic14", 512),
            ("ic09", 512),
            ("ic10", 1024)
        ]

        var body = Data()
        for (osType, size) in chunks {
            let image = MenuBarIconRenderer.renderAppIconImage(pixelSize: size)
            let png = try pngData(from: image, pixelWidth: size, pixelHeight: size)
            let typeBytes = Array(osType.utf8)
            precondition(typeBytes.count == 4)
            body.append(contentsOf: typeBytes)
            var lengthBE = UInt32(8 + png.count).bigEndian
            body.append(Data(bytes: &lengthBE, count: 4))
            body.append(png)
        }

        var icnsData = Data("icns".utf8)
        var totalLengthBE = UInt32(8 + body.count).bigEndian
        icnsData.append(Data(bytes: &totalLengthBE, count: 4))
        icnsData.append(body)

        let url = URL(fileURLWithPath: filePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try icnsData.write(to: url)
    }

    static func renderAppIconSet(to directoryPath: String) throws {
        let dir = URL(fileURLWithPath: directoryPath, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let specs: [(String, Int)] = [
            ("icon_16x16.png", 16),
            ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32),
            ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128),
            ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256),
            ("icon_256x256@2x.png", 512),
            ("icon_512x512.png", 512),
            ("icon_512x512@2x.png", 1024)
        ]

        for (filename, size) in specs {
            let image = MenuBarIconRenderer.renderAppIconImage(pixelSize: size)
            let data = try pngData(from: image, pixelWidth: size, pixelHeight: size)
            try data.write(to: dir.appendingPathComponent(filename))
        }
    }

    static func renderDocumentationPreviews(to directoryPath: String) throws {
        let dir = URL(fileURLWithPath: directoryPath, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // 1. Triple-monitor popover preview (Left Auto-Hide ON, Right Fixed ON)
        let tripleLayout = MonitorLayout(displays: [
            DisplayDescriptor(id: 1, name: "Dell 27\"", frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080), isPrimary: false),
            DisplayDescriptor(id: 2, name: "Studio 5K", frame: CGRect(x: 0, y: -90, width: 2560, height: 1440), isPrimary: true),
            DisplayDescriptor(id: 3, name: "LG 27\"", frame: CGRect(x: 2560, y: 0, width: 1920, height: 1080), isPrimary: false)
        ])
        let tripleView = PopoverPreviewCard(
            layout: tripleLayout,
            leftConfig: SideConfiguration(isEnabled: true, autoHide: true),
            rightConfig: SideConfiguration(isEnabled: true, autoHide: false),
            iconSize: 44,
            revealDelayMs: 100,
            magnification: true,
            launchAtLogin: true
        )
        try renderSwiftUIView(tripleView, to: dir.appendingPathComponent("popover-triple.png"), scale: 2.0)

        // 2. Dual-monitor popover preview (Both Auto-Hide ON)
        let dualLayout = MonitorLayout(displays: [
            DisplayDescriptor(id: 1, name: "MacBook Pro", frame: CGRect(x: -1512, y: 0, width: 1512, height: 982), isPrimary: false),
            DisplayDescriptor(id: 2, name: "LG UltraFine", frame: CGRect(x: 0, y: -120, width: 2560, height: 1440), isPrimary: true)
        ])
        let dualView = PopoverPreviewCard(
            layout: dualLayout,
            leftConfig: SideConfiguration(isEnabled: true, autoHide: true),
            rightConfig: SideConfiguration(isEnabled: true, autoHide: true),
            iconSize: 40,
            revealDelayMs: 75,
            magnification: true,
            launchAtLogin: false
        )
        try renderSwiftUIView(dualView, to: dir.appendingPathComponent("popover-dual.png"), scale: 2.0)

        // 3. Crisp vector Menu Bar Icon showcase
        try renderSwiftUIView(menuBarIconShowcase(), to: dir.appendingPathComponent("menubar-icon-preview.png"), scale: 2.0)
    }

    private static func menuBarIconShowcase() -> some View {
        VStack(spacing: 18) {
            Text("Menu Bar Icon States")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.90))

            HStack(spacing: 18) {
                iconCard(label: "Both Sides On", left: true, right: true, isDark: true)
                iconCard(label: "Left Only", left: true, right: false, isDark: true)
                iconCard(label: "Right Only", left: false, right: true, isDark: true)
                iconCard(label: "Light Menu Bar", left: true, right: true, isDark: false)
            }
        }
        .padding(28)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.13, blue: 0.20),
                    Color(red: 0.06, green: 0.08, blue: 0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .fixedSize()
    }

    private static func iconCard(label: String, left: Bool, right: Bool, isDark: Bool) -> some View {
        let fg: Color = isDark ? .white : Color(red: 0.10, green: 0.12, blue: 0.16)
        return VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isDark ? Color(red: 0.16, green: 0.18, blue: 0.23) : Color(red: 0.93, green: 0.95, blue: 0.98))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.12), lineWidth: 1)
                    )
                    .frame(width: 120, height: 58)

                ThreeMonitorVectorGlyph(leftEnabled: left, rightEnabled: right, color: fg)
                    .frame(width: 56, height: 32)
            }

            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
        }
    }

    private static func renderSwiftUIView<V: View>(_ view: V, to url: URL, scale: CGFloat) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        guard let cgImage = renderer.cgImage else {
            throw NSError(domain: "FlankPreview", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to render SwiftUI view to CGImage"])
        }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "FlankPreview", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG"])
        }
        try data.write(to: url)
    }

    private static func pngData(from image: NSImage, pixelWidth: Int, pixelHeight: Int) throws -> Data {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw NSError(domain: "FlankIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not allocate bitmap rep"])
        }

        rep.size = NSSize(width: pixelWidth, height: pixelHeight)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight))
        NSGraphicsContext.restoreGraphicsState()

        guard let png = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "FlankIcon", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode icon PNG"])
        }
        return png
    }
}

/// Pure vector SwiftUI mirror of `MenuBarIconRenderer` so README close-ups render razor-sharp.
private struct ThreeMonitorVectorGlyph: View {
    let leftEnabled: Bool
    let rightEnabled: Bool
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            let sx = size.width / 26.0
            let sy = size.height / 15.0

            func mapRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                // Convert bottom-left Cocoa coords into top-left Canvas coords
                CGRect(x: x * sx, y: (15.0 - y - h) * sy, width: w * sx, height: h * sy)
            }

            let left = Path(roundedRect: mapRect(0.9, 4.7, 6.1, 5.9), cornerRadius: 1.0 * sx)
            let center = Path(roundedRect: mapRect(8.35, 3.6, 9.3, 8.1), cornerRadius: 1.25 * sx)
            let right = Path(roundedRect: mapRect(19.0, 4.7, 6.1, 5.9), cornerRadius: 1.0 * sx)

            for p in [left, center, right] {
                ctx.stroke(p, with: .color(color), lineWidth: 1.15 * sx)
            }

            let stand = Path(roundedRect: mapRect(10.9, 1.75, 4.2, 1.0), cornerRadius: 0.5 * sx)
            ctx.fill(stand, with: .color(color))

            if leftEnabled {
                let bar = Path(roundedRect: mapRect(1.95, 5.75, 1.0, 3.8), cornerRadius: 0.5 * sx)
                ctx.fill(bar, with: .color(color))
            }
            if rightEnabled {
                let bar = Path(roundedRect: mapRect(23.05, 5.75, 1.0, 3.8), cornerRadius: 0.5 * sx)
                ctx.fill(bar, with: .color(color))
            }
        }
    }
}

/// Renders an exact visual preview of `MenuBarPopoverView` using pure SwiftUI primitives
/// (since `ImageRenderer` replaces native AppKit controls with placeholders).
private struct PopoverPreviewCard: View {
    let layout: MonitorLayout
    let leftConfig: SideConfiguration
    let rightConfig: SideConfiguration
    let iconSize: Int
    let revealDelayMs: Int
    let magnification: Bool
    let launchAtLogin: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.11, green: 0.14, blue: 0.22),
                    Color(red: 0.07, green: 0.09, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack {
                    HStack(spacing: 8) {
                        ThreeMonitorVectorGlyph(
                            leftEnabled: leftConfig.isEnabled,
                            rightEnabled: rightConfig.isEnabled,
                            color: .white
                        )
                        .frame(width: 24, height: 14)

                        Text("Flank")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Text(layout.count == 1 ? "1 Display" : "\(layout.count) Displays")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.68))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }

                // Real MonitorDiagramView (pure SwiftUI — matches app 1:1!)
                MonitorDiagramView(
                    layout: layout,
                    leftConfig: leftConfig,
                    rightConfig: rightConfig,
                    onToggleSide: { _ in }
                )

                // Per-Side Cards
                VStack(spacing: 8) {
                    previewSideCard(side: .left, config: leftConfig)
                    previewSideCard(side: .right, config: rightConfig)
                }

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)

                // Preferences
                VStack(spacing: 10) {
                    previewSliderRow(
                        label: "Icon Size",
                        fraction: Double(iconSize - 32) / 28.0,
                        valueText: "\(iconSize) pt",
                        valueWidth: 36
                    )
                    previewSliderRow(
                        label: "Hover Delay",
                        fraction: Double(revealDelayMs) / 400.0,
                        valueText: "\(revealDelayMs) ms",
                        valueWidth: 44
                    )
                    previewToggleRow(label: "Hover Magnification", isOn: magnification)
                    previewToggleRow(label: "Launch at Login", isOn: launchAtLogin)
                }

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)

                // Footer
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 10.5, weight: .medium))
                        Text("Sync Dock")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.65))

                    Spacer()

                    Text("Quit Flank")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .padding(16)
            .frame(width: 316)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(red: 0.14, green: 0.16, blue: 0.21).opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                    )
            )
            .shadow(color: Color.black.opacity(0.45), radius: 22, x: 0, y: 12)
            .padding(30)
        }
        .environment(\.colorScheme, .dark)
        .fixedSize()
    }

    private func previewSideCard(side: DockSide, config: SideConfiguration) -> some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: side == .left ? "sidebar.left" : "sidebar.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(config.isEnabled ? Color.accentColor : Color.secondary)
                    Text(side.displayName)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white)
                }
                Spacer()
                miniSwitch(isOn: config.isEnabled)
            }

            // Segmented control mockup
            HStack(spacing: 2) {
                Text("Auto-Hide")
                    .font(.system(size: 11, weight: config.autoHide ? .semibold : .regular))
                    .foregroundStyle(config.autoHide ? .white : .white.opacity(0.60))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(config.autoHide ? Color.white.opacity(0.20) : Color.clear)
                    )

                Text("Fixed")
                    .font(.system(size: 11, weight: !config.autoHide ? .semibold : .regular))
                    .foregroundStyle(!config.autoHide ? .white : .white.opacity(0.60))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 3.5)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(!config.autoHide ? Color.white.opacity(0.20) : Color.clear)
                    )
            }
            .padding(2)
            .background(
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(Color.black.opacity(0.26))
            )
            .opacity(config.isEnabled ? 1.0 : 0.45)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.055))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func previewSliderRow(label: String, fraction: Double, valueText: String, valueWidth: CGFloat) -> some View {
        let clamped = min(max(fraction, 0), 1)
        return HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.65))

            GeometryReader { proxy in
                let trackW = proxy.size.width
                let knobX = max(5.5, min(trackW - 5.5, trackW * clamped))
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.16))
                        .frame(height: 3.5)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: knobX, height: 3.5)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 11, height: 11)
                        .shadow(color: Color.black.opacity(0.35), radius: 2, y: 1)
                        .offset(x: knobX - 5.5)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 14)

            Text(valueText)
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.65))
                .frame(width: valueWidth, alignment: .trailing)
        }
    }

    private func previewToggleRow(label: String, isOn: Bool) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.65))
            Spacer()
            miniSwitch(isOn: isOn)
        }
    }

    private func miniSwitch(isOn: Bool) -> some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? Color.accentColor : Color.white.opacity(0.18))
                .frame(width: 26, height: 15)
            Circle()
                .fill(Color.white)
                .frame(width: 11.5, height: 11.5)
                .shadow(color: Color.black.opacity(0.25), radius: 1, y: 0.5)
                .padding(.horizontal, 1.8)
        }
    }
}
