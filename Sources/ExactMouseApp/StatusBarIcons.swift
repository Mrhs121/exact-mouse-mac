import Cocoa
import ExactMouseCore

enum StatusBarIcons {
    /// Draws a crisp Retina precision reticle icon colored by the active ExactMouse mode:
    /// - `.alwaysOn`: Green
    /// - `.on`: Amber / Yellow
    /// - `.off`: Red
    static func icon(for mode: AccelerationMode) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let color: NSColor
            switch mode {
            case .alwaysOn:
                color = NSColor(srgbRed: 0.16, green: 0.80, blue: 0.25, alpha: 1.0)
            case .on:
                color = NSColor(srgbRed: 0.96, green: 0.68, blue: 0.08, alpha: 1.0)
            case .off:
                color = NSColor(srgbRed: 0.94, green: 0.27, blue: 0.24, alpha: 1.0)
            }

            let center = NSPoint(x: rect.midX, y: rect.midY)
            let radius: CGFloat = 5.5

            // Subtle dark halo for contrast on both light and dark menu bars
            let haloColor = NSColor.black.withAlphaComponent(0.22)
            drawReticle(center: center, radius: radius, lineWidth: 2.8, dotRadius: 2.4, color: haloColor, dashed: mode == .off)
            drawReticle(center: center, radius: radius, lineWidth: 1.7, dotRadius: 1.8, color: color, dashed: mode == .off)

            return true
        }
        image.isTemplate = false
        return image
    }

    private static func drawReticle(
        center: NSPoint,
        radius: CGFloat,
        lineWidth: CGFloat,
        dotRadius: CGFloat,
        color: NSColor,
        dashed: Bool
    ) {
        color.setStroke()
        color.setFill()

        let ringRect = NSRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let ring = NSBezierPath(ovalIn: ringRect)
        ring.lineWidth = lineWidth
        if dashed {
            let pattern: [CGFloat] = [2.6, 2.2]
            ring.setLineDash(pattern, count: pattern.count, phase: 0)
        }
        ring.stroke()

        // Four cardinal crosshair ticks
        let tickInner = radius - 1.2
        let tickOuter = radius + 2.4
        let ticks = NSBezierPath()
        ticks.lineWidth = lineWidth
        ticks.lineCapStyle = .round

        // Top
        ticks.move(to: NSPoint(x: center.x, y: center.y + tickInner))
        ticks.line(to: NSPoint(x: center.x, y: center.y + tickOuter))
        // Bottom
        ticks.move(to: NSPoint(x: center.x, y: center.y - tickInner))
        ticks.line(to: NSPoint(x: center.x, y: center.y - tickOuter))
        // Left
        ticks.move(to: NSPoint(x: center.x - tickInner, y: center.y))
        ticks.line(to: NSPoint(x: center.x - tickOuter, y: center.y))
        // Right
        ticks.move(to: NSPoint(x: center.x + tickInner, y: center.y))
        ticks.line(to: NSPoint(x: center.x + tickOuter, y: center.y))
        ticks.stroke()

        if !dashed {
            let dotRect = NSRect(
                x: center.x - dotRadius,
                y: center.y - dotRadius,
                width: dotRadius * 2,
                height: dotRadius * 2
            )
            NSBezierPath(ovalIn: dotRect).fill()
        }
    }
}
