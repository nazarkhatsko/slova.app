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

    // Main gradient: indigo → violet (top-left to bottom-right)
    let gradient = NSGradient(colors: [color(0.43, 0.43, 1.0), color(0.55, 0.38, 0.98), color(0.66, 0.36, 0.94)])!
    gradient.draw(in: shape, angle: -45)

    // Glossy highlight at the top
    ctx.saveGState()
    shape.addClip()
    let gloss = NSBezierPath(ovalIn: NSRect(x: body.minX - body.width * 0.25, y: body.midY,
                                            width: body.width * 1.5, height: body.height * 0.95))
    NSGradient(colors: [color(1, 1, 1, 0.22), color(1, 1, 1, 0)])!.draw(in: gloss, angle: -90)
    ctx.restoreGState()

    // Thin light border
    color(1, 1, 1, 0.28).setStroke()
    let border = NSBezierPath(roundedRect: body.insetBy(dx: s * 0.003, dy: s * 0.003), xRadius: radius, yRadius: radius)
    border.lineWidth = max(1, s * 0.006)
    border.stroke()

    // Book with an "A" — a white closed book; the cover panel shows the gradient through it.
    let bw = s * 0.40, bh = s * 0.50
    let book = NSRect(x: (s - bw) / 2 + s * 0.005, y: (s - bh) / 2 - s * 0.005, width: bw, height: bh)
    let lw = s * 0.042                       // stroke weight of the glyph
    let spine = book.minX + bw * 0.20        // right edge of the spine
    let footTop = book.minY + bh * 0.17      // top edge of the page block at the bottom

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.03, color: color(0.15, 0.05, 0.45, 0.40).cgColor)
    NSColor.white.setFill()
    NSBezierPath(roundedRect: book, xRadius: s * 0.05, yRadius: s * 0.05).fill()
    ctx.restoreGState()

    // Cover panel: cut out of the white book, filled with the background gradient
    let panel = NSRect(x: spine, y: footTop, width: book.maxX - lw - spine, height: book.maxY - lw - footTop)
    let panelPath = NSBezierPath(roundedRect: panel, xRadius: s * 0.022, yRadius: s * 0.022)
    // Page edge: the gap between the cover and the page block, from the spine to the right edge
    let pages = NSRect(x: spine, y: book.minY + bh * 0.085, width: book.maxX - spine, height: lw * 0.55)
    let pagesPath = NSBezierPath(roundedRect: pages, xRadius: lw * 0.27, yRadius: lw * 0.27)
    for cut in [panelPath, pagesPath] {
        ctx.saveGState()
        cut.addClip()
        gradient.draw(in: shape, angle: -45)
        ctx.restoreGState()
    }

    // The "A" on the cover
    let base = NSFont.systemFont(ofSize: bh * 0.46, weight: .heavy)
    let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: bh * 0.46) } ?? base
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let letter = NSAttributedString(string: "A", attributes: [.font: font, .foregroundColor: NSColor.white, .paragraphStyle: para])
    let lh = letter.size().height
    letter.draw(in: NSRect(x: panel.minX, y: panel.midY - lh / 2 + bh * 0.015, width: panel.width, height: lh))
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
