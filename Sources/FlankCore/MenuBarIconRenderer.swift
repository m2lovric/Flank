import AppKit
import CoreGraphics

public enum MenuBarIconRenderer {
    public static let iconSize = NSSize(width: 26, height: 15)

    /// Renders a clean, modern, small three-monitor template icon for the macOS menu bar.
    /// Enabled outer dock sides are subtly accented with crisp vertical flank bars.
    public static func renderTemplateIcon(leftEnabled: Bool = true, rightEnabled: Bool = true) -> NSImage {
        let image = NSImage(size: iconSize, flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()

            // Three sleek rounded bezel-less widescreen monitors (center slightly larger for balance)
            let leftScreen = NSRect(x: 0.9, y: 4.7, width: 6.1, height: 5.9)
            let centerScreen = NSRect(x: 8.35, y: 3.6, width: 9.3, height: 8.1)
            let rightScreen = NSRect(x: 19.0, y: 4.7, width: 6.1, height: 5.9)

            for (rect, radius) in [(leftScreen, CGFloat(1.0)), (centerScreen, CGFloat(1.25)), (rightScreen, CGFloat(1.0))] {
                let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
                path.lineWidth = 1.15
                path.stroke()
            }

            // Minimal floating base bar beneath the center display
            let standPath = NSBezierPath(
                roundedRect: NSRect(x: 10.9, y: 1.75, width: 4.2, height: 1.0),
                xRadius: 0.5,
                yRadius: 0.5
            )
            standPath.fill()

            // Outer flank dock indicator pills
            if leftEnabled {
                let leftBar = NSBezierPath(
                    roundedRect: NSRect(x: 1.95, y: 5.75, width: 1.0, height: 3.8),
                    xRadius: 0.5,
                    yRadius: 0.5
                )
                leftBar.fill()
            }

            if rightEnabled {
                let rightBar = NSBezierPath(
                    roundedRect: NSRect(x: 23.05, y: 5.75, width: 1.0, height: 3.8),
                    xRadius: 0.5,
                    yRadius: 0.5
                )
                rightBar.fill()
            }

            return true
        }
        image.isTemplate = true
        return image
    }

    /// Renders a polished full-color macOS application icon at the requested pixel dimension.
    public static func renderAppIconImage(pixelSize: Int) -> NSImage {
        let size = CGFloat(pixelSize)
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        guard let ctx = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            return image
        }

        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        let inset = size * 0.085
        let squircleRect = rect.insetBy(dx: inset, dy: inset)
        let cornerRadius = squircleRect.width * 0.225

        // Background shadow + modern dark-slate squircle
        ctx.saveGState()
        let bgPath = CGPath(roundedRect: squircleRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
        ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.025), blur: size * 0.06, color: NSColor.black.withAlphaComponent(0.32).cgColor)
        ctx.addPath(bgPath)
        ctx.setFillColor(NSColor(calibratedRed: 0.09, green: 0.11, blue: 0.16, alpha: 1.0).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        // Clip to squircle for gradient + crisp inner stroke
        ctx.saveGState()
        ctx.addPath(bgPath)
        ctx.clip()

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let gradientColors = [
            NSColor(calibratedRed: 0.14, green: 0.19, blue: 0.30, alpha: 1.0).cgColor,
            NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.13, alpha: 1.0).cgColor
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: colorSpace, colors: gradientColors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                gradient,
                start: CGPoint(x: squircleRect.midX, y: squircleRect.maxY),
                end: CGPoint(x: squircleRect.midX, y: squircleRect.minY),
                options: []
            )
        }

        // Subtle radial glow behind center monitor
        let glowColors = [
            NSColor(calibratedRed: 0.24, green: 0.56, blue: 1.0, alpha: 0.22).cgColor,
            NSColor(calibratedRed: 0.24, green: 0.56, blue: 1.0, alpha: 0.0).cgColor
        ] as CFArray
        if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            let center = CGPoint(x: squircleRect.midX, y: squircleRect.midY + squircleRect.height * 0.04)
            ctx.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: squircleRect.width * 0.52, options: [])
        }
        ctx.restoreGState()

        // Subtle top rim highlight
        ctx.saveGState()
        ctx.addPath(bgPath)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.14).cgColor)
        ctx.setLineWidth(max(1.0, size * 0.012))
        ctx.strokePath()
        ctx.restoreGState()

        // Three minimalist widescreen monitors
        let w = squircleRect.width
        let h = squircleRect.height
        let ox = squircleRect.minX
        let oy = squircleRect.minY

        let leftMon = CGRect(x: ox + w * 0.085, y: oy + h * 0.415, width: w * 0.225, height: h * 0.215)
        let centerMon = CGRect(x: ox + w * 0.34, y: oy + h * 0.365, width: w * 0.32, height: h * 0.315)
        let rightMon = CGRect(x: ox + w * 0.69, y: oy + h * 0.415, width: w * 0.225, height: h * 0.215)

        for (monRect, isCenter) in [(leftMon, false), (centerMon, true), (rightMon, false)] {
            let monRadius = w * (isCenter ? 0.04 : 0.032)
            let monPath = CGPath(roundedRect: monRect, cornerWidth: monRadius, cornerHeight: monRadius, transform: nil)
            ctx.saveGState()
            ctx.addPath(monPath)
            ctx.setFillColor(NSColor.white.withAlphaComponent(isCenter ? 0.14 : 0.09).cgColor)
            ctx.fillPath()
            ctx.addPath(monPath)
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(isCenter ? 0.88 : 0.66).cgColor)
            ctx.setLineWidth(max(1.0, w * 0.022))
            ctx.strokePath()
            ctx.restoreGState()
        }

        // Minimal stand under center monitor
        let standRect = CGRect(x: ox + w * 0.425, y: oy + h * 0.295, width: w * 0.15, height: h * 0.032)
        let standPath = CGPath(roundedRect: standRect, cornerWidth: standRect.height / 2, cornerHeight: standRect.height / 2, transform: nil)
        ctx.addPath(standPath)
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.68).cgColor)
        ctx.fillPath()

        // Luminous left & right flank dock pills
        let barW = w * 0.042
        let barH = h * 0.135
        let leftBar = CGRect(x: leftMon.minX + w * 0.030, y: leftMon.midY - barH / 2, width: barW, height: barH)
        let rightBar = CGRect(x: rightMon.maxX - w * 0.030 - barW, y: rightMon.midY - barH / 2, width: barW, height: barH)

        let accent = NSColor(calibratedRed: 0.34, green: 0.72, blue: 1.0, alpha: 1.0)
        for bar in [leftBar, rightBar] {
            ctx.saveGState()
            let barPath = CGPath(roundedRect: bar, cornerWidth: barW / 2, cornerHeight: barW / 2, transform: nil)
            ctx.setShadow(offset: .zero, blur: w * 0.04, color: accent.withAlphaComponent(0.75).cgColor)
            ctx.addPath(barPath)
            ctx.setFillColor(accent.cgColor)
            ctx.fillPath()
            ctx.restoreGState()
        }

        image.unlockFocus()
        return image
    }
}
