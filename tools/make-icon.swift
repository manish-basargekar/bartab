// Draws Bartab's app icon and writes Resources/AppIcon.icns.
// Run from the project folder: swift tools/make-icon.swift
// A dark squircle with a menu bar across the top and a panel hanging from one of its icons.
import AppKit

func draw(_ px: Int) -> Data {
    let s = Double(px) / 1024
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: s, y: s)

    // Body: Apple's icon grid puts an 824pt squircle inside the 1024 canvas.
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowBlurRadius = 24
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    NSColor.black.setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()
    // Aqua blue #1660D0 (early Mac OS X), lighter at the top like the classic desktop.
    NSGradient(colors: [NSColor(srgbRed: 0.24, green: 0.58, blue: 0.94, alpha: 1),
                        NSColor(srgbRed: 0.05, green: 0.31, blue: 0.75, alpha: 1)])!
        .draw(in: shape, angle: -90)

    shape.addClip()
    // Menu bar strip.
    NSColor.white.withAlphaComponent(0.14).setFill()
    NSRect(x: 100, y: 790, width: 824, height: 134).fill()
    // Small icons in the bar; the highlighted one is the "perched" site.
    NSColor.white.withAlphaComponent(0.45).setFill()
    for x in [560.0, 820.0] { NSBezierPath(ovalIn: NSRect(x: x, y: 838, width: 38, height: 38)).fill() }
    NSColor.white.setFill()
    let ring = NSBezierPath(ovalIn: NSRect(x: 676, y: 828, width: 58, height: 58))
    ring.lineWidth = 10
    NSColor.white.setStroke()
    ring.stroke()
    let tri = NSBezierPath()
    tri.move(to: NSPoint(x: 697, y: 841)); tri.line(to: NSPoint(x: 720, y: 857)); tri.line(to: NSPoint(x: 697, y: 873)); tri.close()
    tri.fill()

    // Panel hanging below it, with a caret pointing up.
    let panel = NSBezierPath(roundedRect: NSRect(x: 360, y: 210, width: 500, height: 520), xRadius: 56, yRadius: 56)
    let caret = NSBezierPath()
    caret.move(to: NSPoint(x: 660, y: 700)); caret.line(to: NSPoint(x: 705, y: 772)); caret.line(to: NSPoint(x: 750, y: 700)); caret.close()
    NSGraphicsContext.saveGraphicsState()
    let ps = NSShadow()
    ps.shadowColor = NSColor.black.withAlphaComponent(0.35)
    ps.shadowBlurRadius = 30
    ps.shadowOffset = NSSize(width: 0, height: -12)
    ps.set()
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)   // one shadow for panel + caret together
    NSColor.white.setFill()
    panel.fill()
    caret.fill()
    ctx.endTransparencyLayer()
    NSGraphicsContext.restoreGraphicsState()
    // Content lines inside the panel.
    NSColor(srgbRed: 0.086, green: 0.376, blue: 0.816, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 410, y: 520, width: 400, height: 160), xRadius: 28, yRadius: 28).fill()
    NSColor(srgbRed: 0.086, green: 0.376, blue: 0.816, alpha: 0.25).setFill()
    for (y, w) in [(450.0, 340.0), (390.0, 260.0), (330.0, 300.0)] {
        NSBezierPath(roundedRect: NSRect(x: 410, y: y, width: w, height: 30), xRadius: 15, yRadius: 15).fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let set = URL(fileURLWithPath: "build/AppIcon.iconset")
try? FileManager.default.removeItem(at: set)
try! FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try! draw(base).write(to: set.appendingPathComponent("icon_\(base)x\(base).png"))
    try! draw(base * 2).write(to: set.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try! draw(1024).write(to: URL(fileURLWithPath: "build/AppIcon-1024.png"))
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", set.path, "-o", "Resources/AppIcon.icns"]
try! p.run()
p.waitUntilExit()
print("wrote Resources/AppIcon.icns")
