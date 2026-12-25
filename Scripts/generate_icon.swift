import AppKit
import CoreGraphics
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

/// Builds a smooth continuous macOS squircle path inside `rect`.
func squirclePath(in rect: CGRect, radius: CGFloat) -> CGPath {
    // CGPath(roundedRect:...) with ~0.225 * width approximates the macOS icon silhouette cleanly;
    // using bezier control points gives an even smoother continuous curvature.
    let path = CGMutablePath()
    let minX = rect.minX, maxX = rect.maxX
    let minY = rect.minY, maxY = rect.maxY
    let r = min(radius, min(rect.width, rect.height) / 2.0)
    let c = r * 0.448 // smooth superellipse handle factor

    path.move(to: CGPoint(x: minX + r, y: minY))
    path.addLine(to: CGPoint(x: maxX - r, y: minY))
    path.addCurve(
        to: CGPoint(x: maxX, y: minY + r),
        control1: CGPoint(x: maxX - c, y: minY),
        control2: CGPoint(x: maxX, y: minY + c)
    )
    path.addLine(to: CGPoint(x: maxX, y: maxY - r))
    path.addCurve(
        to: CGPoint(x: maxX - r, y: maxY),
        control1: CGPoint(x: maxX, y: maxY - c),
        control2: CGPoint(x: maxX - c, y: maxY)
    )
    path.addLine(to: CGPoint(x: minX + r, y: maxY))
    path.addCurve(
        to: CGPoint(x: minX, y: maxY - r),
        control1: CGPoint(x: minX + c, y: maxY),
        control2: CGPoint(x: minX, y: maxY - c)
    )
    path.addLine(to: CGPoint(x: minX, y: minY + r))
    path.addCurve(
        to: CGPoint(x: minX + r, y: minY),
        control1: CGPoint(x: minX, y: minY + c),
        control2: CGPoint(x: minX + c, y: minY)
    )
    path.closeSubpath()
    return path
}

func renderIcon(pixels: Int) -> Data {
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> CGColor {
        CGColor(colorSpace: colorSpace, components: [r, g, b, a])!
    }
    let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
    let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: bitmapInfo.rawValue
    )!

    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let s = CGFloat(pixels)
    // Standard macOS Big Sur+ icon inset (~9.8% margin -> 824x824 on 1024 canvas)
    let inset = s * 0.0975
    let cardRect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cardRadius = cardRect.width * 0.228
    let cardPath = squirclePath(in: cardRect, radius: cardRadius)

    // 1. Soft macOS ambient drop shadow behind squircle
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.018),
        blur: s * 0.036,
        color: CGColor(colorSpace: colorSpace, components: [0, 0, 0, 0.36])
    )
    ctx.addPath(cardPath)
    ctx.setFillColor(rgba(0.09, 0.11, 0.14, 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // 2. Clipped card interior: deep graphite studio gradient + subtle emerald ambient glow
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.clip()

    let bgColors = [
        CGColor(colorSpace: colorSpace, components: [0.20, 0.23, 0.29, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.11, 0.13, 0.17, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.06, 0.07, 0.10, 1.0])!,
    ] as CFArray
    let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.55, 1.0])!
    ctx.drawLinearGradient(
        bgGradient,
        start: CGPoint(x: cardRect.midX, y: cardRect.maxY),
        end: CGPoint(x: cardRect.midX, y: cardRect.minY),
        options: []
    )

    // Subtle top-center studio spotlight
    let spotColors = [
        CGColor(colorSpace: colorSpace, components: [0.34, 0.40, 0.50, 0.28])!,
        CGColor(colorSpace: colorSpace, components: [0.20, 0.24, 0.30, 0.0])!,
    ] as CFArray
    let spotGradient = CGGradient(colorsSpace: colorSpace, colors: spotColors, locations: [0.0, 1.0])!
    ctx.drawRadialGradient(
        spotGradient,
        startCenter: CGPoint(x: cardRect.midX, y: cardRect.maxY - cardRect.height * 0.12),
        startRadius: 0,
        endCenter: CGPoint(x: cardRect.midX, y: cardRect.maxY - cardRect.height * 0.12),
        endRadius: cardRect.width * 0.65,
        options: []
    )

    // Soft emerald precision aura centered behind mouse
    let auraColors = [
        CGColor(colorSpace: colorSpace, components: [0.18, 0.85, 0.45, 0.22])!,
        CGColor(colorSpace: colorSpace, components: [0.12, 0.72, 0.42, 0.06])!,
        CGColor(colorSpace: colorSpace, components: [0.08, 0.50, 0.35, 0.0])!,
    ] as CFArray
    let auraGradient = CGGradient(colorsSpace: colorSpace, colors: auraColors, locations: [0.0, 0.5, 1.0])!
    ctx.drawRadialGradient(
        auraGradient,
        startCenter: CGPoint(x: cardRect.midX, y: cardRect.midY + cardRect.height * 0.06),
        startRadius: 0,
        endCenter: CGPoint(x: cardRect.midX, y: cardRect.midY + cardRect.height * 0.06),
        endRadius: cardRect.width * 0.46,
        options: []
    )

    // Ultra-subtle precision calibration ring etched into background
    let calibRadius = cardRect.width * 0.37
    let calibRect = CGRect(
        x: cardRect.midX - calibRadius,
        y: cardRect.midY - calibRadius,
        width: calibRadius * 2,
        height: calibRadius * 2
    )
    ctx.setStrokeColor(rgba(1.0, 1.0, 1.0, 0.06))
    ctx.setLineWidth(max(1.0, s * 0.0025))
    ctx.strokeEllipse(in: calibRect)

    // Tiny subtle cardinal ticks on the etched ring
    let tickLen = cardRect.width * 0.032
    ctx.setStrokeColor(rgba(0.35, 0.92, 0.55, 0.28))
    ctx.setLineWidth(max(1.0, s * 0.0035))
    ctx.setLineCap(.round)
    let cx = cardRect.midX, cy = cardRect.midY
    for (dx, dy) in [(0.0, 1.0), (0.0, -1.0), (1.0, 0.0), (-1.0, 0.0)] {
        ctx.move(to: CGPoint(x: cx + CGFloat(dx) * (calibRadius - tickLen * 0.5), y: cy + CGFloat(dy) * (calibRadius - tickLen * 0.5)))
        ctx.addLine(to: CGPoint(x: cx + CGFloat(dx) * (calibRadius + tickLen * 0.8), y: cy + CGFloat(dy) * (calibRadius + tickLen * 0.8)))
    }
    ctx.strokePath()

    // 3. Sculptural Silver-Titanium Ergonomic Mouse Silhouette
    let mouseW = cardRect.width * 0.40
    let mouseH = cardRect.height * 0.62
    let mouseRect = CGRect(
        x: cardRect.midX - mouseW / 2.0,
        y: cardRect.midY - mouseH / 2.0,
        width: mouseW,
        height: mouseH
    )
    let mousePath = CGPath(
        roundedRect: mouseRect,
        cornerWidth: mouseW * 0.48,
        cornerHeight: mouseW * 0.48,
        transform: nil
    )

    // Grounded soft shadow beneath mouse body
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.026),
        blur: s * 0.048,
        color: CGColor(colorSpace: colorSpace, components: [0, 0, 0, 0.55])
    )
    ctx.addPath(mousePath)
    ctx.setFillColor(rgba(0.88, 0.90, 0.94, 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Mouse metallic body shading
    ctx.saveGState()
    ctx.addPath(mousePath)
    ctx.clip()

    let mouseColors = [
        CGColor(colorSpace: colorSpace, components: [0.97, 0.98, 0.99, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.87, 0.89, 0.93, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.71, 0.75, 0.81, 1.0])!,
    ] as CFArray
    let mouseGradient = CGGradient(colorsSpace: colorSpace, colors: mouseColors, locations: [0.0, 0.55, 1.0])!
    ctx.drawLinearGradient(
        mouseGradient,
        start: CGPoint(x: mouseRect.midX, y: mouseRect.maxY),
        end: CGPoint(x: mouseRect.midX, y: mouseRect.minY),
        options: []
    )

    // Subtle lateral 3D curvature shading (darker edges, brighter ridge down the center)
    let sideColors = [
        CGColor(colorSpace: colorSpace, components: [0.15, 0.18, 0.24, 0.18])!,
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.22])!,
        CGColor(colorSpace: colorSpace, components: [0.15, 0.18, 0.24, 0.18])!,
    ] as CFArray
    let sideGradient = CGGradient(colorsSpace: colorSpace, colors: sideColors, locations: [0.0, 0.5, 1.0])!
    ctx.drawLinearGradient(
        sideGradient,
        start: CGPoint(x: mouseRect.minX, y: mouseRect.midY),
        end: CGPoint(x: mouseRect.maxX, y: mouseRect.midY),
        options: []
    )

    // Delicate button divider seam (top vertical + subtle horizontal curve)
    let splitY = mouseRect.maxY - mouseRect.height * 0.37
    ctx.setStrokeColor(rgba(0.15, 0.18, 0.24, 0.14))
    ctx.setLineWidth(max(1.0, s * 0.003))
    ctx.move(to: CGPoint(x: mouseRect.midX, y: mouseRect.maxY))
    ctx.addLine(to: CGPoint(x: mouseRect.midX, y: splitY))
    ctx.strokePath()

    ctx.move(to: CGPoint(x: mouseRect.minX, y: splitY + mouseRect.height * 0.015))
    ctx.addQuadCurve(
        to: CGPoint(x: mouseRect.maxX, y: splitY + mouseRect.height * 0.015),
        control: CGPoint(x: mouseRect.midX, y: splitY - mouseRect.height * 0.03)
    )
    ctx.strokePath()

    // Inner white top specular rim on mouse shell
    ctx.setStrokeColor(rgba(1.0, 1.0, 1.0, 0.75))
    ctx.setLineWidth(max(1.0, s * 0.005))
    ctx.addPath(mousePath)
    ctx.strokePath()
    ctx.restoreGState()

    // 4. Recessed Precision Scroll Wheel with Glowing Emerald Core
    let slotW = mouseW * 0.21
    let slotH = mouseH * 0.22
    let slotRect = CGRect(
        x: mouseRect.midX - slotW / 2.0,
        y: mouseRect.maxY - mouseH * 0.305,
        width: slotW,
        height: slotH
    )
    let slotPath = CGPath(roundedRect: slotRect, cornerWidth: slotW / 2.0, cornerHeight: slotW / 2.0, transform: nil)
    ctx.addPath(slotPath)
    ctx.setFillColor(rgba(0.10, 0.12, 0.16, 1.0))
    ctx.fillPath()

    // Glowing emerald precision pill inside the scroll wheel recess
    let wheelRect = slotRect.insetBy(dx: slotW * 0.20, dy: slotW * 0.20)
    let wheelPath = CGPath(roundedRect: wheelRect, cornerWidth: wheelRect.width / 2.0, cornerHeight: wheelRect.width / 2.0, transform: nil)

    ctx.saveGState()
    ctx.setShadow(
        offset: .zero,
        blur: s * 0.020,
        color: CGColor(colorSpace: colorSpace, components: [0.18, 0.88, 0.42, 0.75])
    )
    ctx.addPath(wheelPath)
    ctx.setFillColor(rgba(0.19, 0.84, 0.38, 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(wheelPath)
    ctx.clip()
    let wheelColors = [
        CGColor(colorSpace: colorSpace, components: [0.42, 0.98, 0.58, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.16, 0.80, 0.36, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.09, 0.58, 0.26, 1.0])!,
    ] as CFArray
    let wheelGradient = CGGradient(colorsSpace: colorSpace, colors: wheelColors, locations: [0.0, 0.5, 1.0])!
    ctx.drawLinearGradient(
        wheelGradient,
        start: CGPoint(x: wheelRect.midX, y: wheelRect.maxY),
        end: CGPoint(x: wheelRect.midX, y: wheelRect.minY),
        options: []
    )
    ctx.restoreGState()

    // 5. Crisp Glass Rim Highlight around the Outer Squircle
    ctx.restoreGState() // exit card clip
    ctx.saveGState()
    let borderPath = squirclePath(in: cardRect.insetBy(dx: max(0.5, s * 0.002), dy: max(0.5, s * 0.002)), radius: cardRadius)
    ctx.addPath(borderPath)
    ctx.setLineWidth(max(1.0, s * 0.004))
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    let rimColors = [
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.28])!,
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.05])!,
    ] as CFArray
    let rimGradient = CGGradient(colorsSpace: colorSpace, colors: rimColors, locations: [0.0, 1.0])!
    ctx.drawLinearGradient(
        rimGradient,
        start: CGPoint(x: cardRect.midX, y: cardRect.maxY),
        end: CGPoint(x: cardRect.midX, y: cardRect.minY),
        options: []
    )
    ctx.restoreGState()

    let cgImage = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: .png, properties: [:])!
}

for (filename, pixels) in specs {
    let data = renderIcon(pixels: pixels)
    try data.write(to: outputDir.appendingPathComponent(filename))
}
