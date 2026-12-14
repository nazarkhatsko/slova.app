// Generates AppIcon.iconset (all sizes); iconutil then turns it into an .icns file.
// Usage: swift scripts/make_icon.swift <output-folder.iconset>
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r, green: g, blue: b, alpha: a)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let s = CGFloat(px)

    // macOS icon grid: the body takes ~80% of the canvas.
    let inset = s * 0.098
    let body = NSRect(x: inset, y: inset + s * 0.01, width: s - inset * 2, height: s - inset * 2)
    let radius = body.width * 0.225
    let shape = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)

    // Drop shadow under the icon
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.035, color: color(0.1, 0.05, 0.3, 0.45).cgColor)
    color(0.36, 0.36, 0.97).setFill()
    shape.fill()
    ctx.restoreGState()

    // Main gradient: indigo → violet → pink
    NSGradient(colors: [color(0.40, 0.40, 1.0), color(0.60, 0.34, 0.96), color(0.93, 0.40, 0.66)])!
        .draw(in: shape, angle: -55)

    // Glossy highlight at the top
    ctx.saveGState()
    shape.addClip()
    let gloss = NSBezierPath(ovalIn: NSRect(x: body.minX - body.width * 0.25, y: body.midY,
                                            width: body.width * 1.5, height: body.height * 0.95))
    NSGradient(colors: [color(1, 1, 1, 0.28), color(1, 1, 1, 0)])!.draw(in: gloss, angle: -90)
    ctx.restoreGState()

    // Thin light border
    color(1, 1, 1, 0.25).setStroke()
    let border = NSBezierPath(roundedRect: body.insetBy(dx: s * 0.003, dy: s * 0.003), xRadius: radius, yRadius: radius)
    border.lineWidth = max(1, s * 0.006)
    border.stroke()

    // "Aa" glyph
    let base = NSFont.systemFont(ofSize: s * 0.37, weight: .heavy)
    let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: s * 0.37) } ?? base
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let text = NSAttributedString(string: "Aa", attributes: [.font: font, .foregroundColor: NSColor.white, .paragraphStyle: para])
    let size = text.size()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.01), blur: s * 0.025, color: color(0.15, 0.05, 0.4, 0.45).cgColor)
    text.draw(in: NSRect(x: body.minX, y: body.midY - size.height / 2 + s * 0.035, width: body.width, height: size.height))
    ctx.restoreGState()

    // Checkmark badge (learned)
    let r = s * 0.115
    let center = CGPoint(x: body.maxX - r * 1.15, y: body.minY + r * 1.15)
    let badge = NSBezierPath(ovalIn: NSRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.006), blur: s * 0.02, color: color(0, 0.2, 0.15, 0.4).cgColor)
    NSGradient(colors: [color(0.18, 0.84, 0.60), color(0.08, 0.66, 0.76)])!.draw(in: badge, angle: -60)
    ctx.restoreGState()
    color(1, 1, 1, 0.9).setStroke()
    badge.lineWidth = max(1, s * 0.012)
    badge.stroke()
    let check = NSBezierPath()
    check.move(to: CGPoint(x: center.x - r * 0.45, y: center.y + r * 0.02))
    check.line(to: CGPoint(x: center.x - r * 0.10, y: center.y - r * 0.33))
    check.line(to: CGPoint(x: center.x + r * 0.48, y: center.y + r * 0.35))
    check.lineWidth = max(1.5, s * 0.022)
    check.lineCapStyle = .round
    check.lineJoinStyle = .round
    NSColor.white.setStroke()
    check.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try render(base * scale).write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
    }
}
print("✓ Icons generated in \(outDir)")
