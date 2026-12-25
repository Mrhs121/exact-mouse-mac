import Cocoa
import ExactMouseCore

enum StatusBarIcons {
    /// Renders a clean macOS-native menu bar mouse icon using SF Symbols (`computermouse`)
    /// paired with a subtle status dot:
    /// - `.alwaysOn`: Filled mouse + green dot
    /// - `.on`: Filled mouse + amber dot
    /// - `.off`: Outline mouse + subtle red dot
    static func icon(for mode: AccelerationMode) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let symbolName = (mode == .off) ? "computermouse" : "computermouse.fill"
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)

            if let baseSymbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: "ExactMouse")?
                .withSymbolConfiguration(config) {
                let symbolSize = baseSymbol.size
                let drawRect = NSRect(
                    x: (rect.width - symbolSize.width) / 2.0 - 1.0,
                    y: (rect.height - symbolSize.height) / 2.0,
                    width: symbolSize.width,
                    height: symbolSize.height
                )

                // Tint symbol with adaptive menu bar foreground color
                let tintAlpha: CGFloat = (mode == .off) ? 0.65 : 1.0
                let tintColor = NSColor.labelColor.withAlphaComponent(tintAlpha)

                let tinted = NSImage(size: symbolSize, flipped: false) { symRect in
                    baseSymbol.draw(in: symRect)
                    tintColor.set()
                    symRect.fill(using: .sourceAtop)
                    return true
                }
                tinted.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            }

            // Crisp status indicator dot at bottom-right with clean knockout ring
            let dotDiameter: CGFloat = 5.2
            let dotRect = NSRect(
                x: rect.maxX - dotDiameter - 1.2,
                y: 1.6,
                width: dotDiameter,
                height: dotDiameter
            )

            // Punch a clean transparent gap around the dot so it separates cleanly from the mouse glyph
            let cutoutRect = dotRect.insetBy(dx: -1.1, dy: -1.1)
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(ovalIn: cutoutRect).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver

            let dotColor: NSColor
            switch mode {
            case .alwaysOn:
                dotColor = NSColor(srgbRed: 0.19, green: 0.82, blue: 0.35, alpha: 1.0) // macOS green
            case .on:
                dotColor = NSColor(srgbRed: 1.00, green: 0.70, blue: 0.00, alpha: 1.0) // macOS amber
            case .off:
                dotColor = NSColor(srgbRed: 1.00, green: 0.27, blue: 0.23, alpha: 0.85) // macOS red
            }
            dotColor.setFill()
            NSBezierPath(ovalIn: dotRect).fill()

            return true
        }
        image.isTemplate = false
        return image
    }
}
