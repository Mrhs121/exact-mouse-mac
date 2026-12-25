import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: swift generate_icon.swift <output_iconset_dir>\n", stderr)
    exit(1)
}

let outputDir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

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
    ("icon_512x512@2x.png", 1024),
]

func renderIcon(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let s = CGFloat(pixels)
    let inset = s * 0.08
    let bgRect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cornerRadius = bgRect.width * 0.225

    // Dark sleek squircle background with subtle gradient
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: cornerRadius, yRadius: cornerRadius)
    let gradient = NSGradient(
        starting: NSColor(srgbRed: 0.14, green: 0.16, blue: 0.20, alpha: 1.0),
        ending: NSColor(srgbRed: 0.06, green: 0.07, blue: 0.09, alpha: 1.0)
    )!
    gradient.draw(in: bgPath, angle: -90)

    // Subtle inner rim highlight
    NSColor.white.withAlphaComponent(0.12).setStroke()
    bgPath.lineWidth = max(1.0, s * 0.012)
    bgPath.stroke()

    let center = NSPoint(x: s * 0.5, y: s * 0.5)
    let radius = s * 0.24
    let strokeWidth = max(1.5, s * 0.048)

    // Precision emerald crosshair
    let accent = NSColor(srgbRed: 0.18, green: 0.84, blue: 0.35, alpha: 1.0)
    accent.setStroke()
    accent.setFill()

    let ring = NSBezierPath(ovalIn: NSRect(
        x: center.x - radius,
        y: center.y - radius,
        width: radius * 2,
        height: radius * 2
    ))
    ring.lineWidth = strokeWidth
    ring.stroke()

    let tickInner = radius - s * 0.055
    let tickOuter = radius + s * 0.105
    let ticks = NSBezierPath()
    ticks.lineWidth = strokeWidth
    ticks.lineCapStyle = .round

    ticks.move(to: NSPoint(x: center.x, y: center.y + tickInner))
    ticks.line(to: NSPoint(x: center.x, y: center.y + tickOuter))
    ticks.move(to: NSPoint(x: center.x, y: center.y - tickInner))
    ticks.line(to: NSPoint(x: center.x, y: center.y - tickOuter))
    ticks.move(to: NSPoint(x: center.x - tickInner, y: center.y))
    ticks.line(to: NSPoint(x: center.x - tickOuter, y: center.y))
    ticks.move(to: NSPoint(x: center.x + tickInner, y: center.y))
    ticks.line(to: NSPoint(x: center.x + tickOuter, y: center.y))
    ticks.stroke()

    let dotRadius = s * 0.062
    NSBezierPath(ovalIn: NSRect(
        x: center.x - dotRadius,
        y: center.y - dotRadius,
        width: dotRadius * 2,
        height: dotRadius * 2
    )).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for (filename, pixels) in specs {
    let data = renderIcon(pixels: pixels)
    try data.write(to: outputDir.appendingPathComponent(filename))
}
