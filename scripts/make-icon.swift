// Draws Resources/AppIcon.icns: a document with a folded corner and a plus badge on the Easy apps' dark tile.
// Run: swift scripts/make-icon.swift (needs iconutil).
import AppKit

func draw(size: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = size / 1024

    // Tile: dark graphite squircle with a soft top light, inset like Apple's grid (824 of 1024).
    let tile = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185 * s, yRadius: 185 * s)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 24 * s; shadow.shadowOffset = NSSize(width: 0, height: -10 * s); shadow.set()
    NSColor(calibratedWhite: 0.13, alpha: 1).setFill(); tilePath.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: NSColor(calibratedWhite: 0.22, alpha: 1), ending: NSColor(calibratedWhite: 0.10, alpha: 1))!
        .draw(in: tilePath, angle: -90)
    NSColor(calibratedWhite: 1, alpha: 0.08).setStroke(); tilePath.lineWidth = 3 * s; tilePath.stroke()

    // Document with a folded top-right corner.
    let x0 = 300 * s, y0 = 230 * s, w = 380 * s, h = 500 * s, fold = 120 * s
    let doc = NSBezierPath()
    doc.move(to: NSPoint(x: x0 + 36 * s, y: y0))
    doc.line(to: NSPoint(x: x0 + w - 36 * s, y: y0))
    doc.curve(to: NSPoint(x: x0 + w, y: y0 + 36 * s), controlPoint1: NSPoint(x: x0 + w - 16 * s, y: y0), controlPoint2: NSPoint(x: x0 + w, y: y0 + 16 * s))
    doc.line(to: NSPoint(x: x0 + w, y: y0 + h - fold))
    doc.line(to: NSPoint(x: x0 + w - fold, y: y0 + h))
    doc.line(to: NSPoint(x: x0 + 36 * s, y: y0 + h))
    doc.curve(to: NSPoint(x: x0, y: y0 + h - 36 * s), controlPoint1: NSPoint(x: x0 + 16 * s, y: y0 + h), controlPoint2: NSPoint(x: x0, y: y0 + h - 16 * s))
    doc.line(to: NSPoint(x: x0, y: y0 + 36 * s))
    doc.curve(to: NSPoint(x: x0 + 36 * s, y: y0), controlPoint1: NSPoint(x: x0, y: y0 + 16 * s), controlPoint2: NSPoint(x: x0 + 16 * s, y: y0))
    doc.close()
    NSGradient(starting: NSColor(calibratedRed: 0.93, green: 0.96, blue: 1.0, alpha: 1),
               ending: NSColor(calibratedRed: 0.72, green: 0.83, blue: 0.97, alpha: 1))!.draw(in: doc, angle: -90)

    let corner = NSBezierPath()
    corner.move(to: NSPoint(x: x0 + w - fold, y: y0 + h))
    corner.line(to: NSPoint(x: x0 + w - fold, y: y0 + h - fold + 24 * s))
    corner.curve(to: NSPoint(x: x0 + w - fold + 24 * s, y: y0 + h - fold),
                 controlPoint1: NSPoint(x: x0 + w - fold, y: y0 + h - fold + 10 * s), controlPoint2: NSPoint(x: x0 + w - fold + 10 * s, y: y0 + h - fold))
    corner.line(to: NSPoint(x: x0 + w, y: y0 + h - fold))
    corner.close()
    NSColor(calibratedRed: 0.55, green: 0.68, blue: 0.88, alpha: 1).setFill(); corner.fill()

    // Text lines.
    NSColor(calibratedRed: 0.45, green: 0.58, blue: 0.80, alpha: 0.55).setFill()
    for (i, lw) in [240.0, 290.0, 200.0].enumerated() {
        NSBezierPath(roundedRect: NSRect(x: x0 + 56 * s, y: y0 + h - 200 * s - CGFloat(i) * 62 * s, width: CGFloat(lw) * s, height: 26 * s),
                     xRadius: 13 * s, yRadius: 13 * s).fill()
    }

    // Plus badge, bottom right.
    let badge = NSRect(x: 560 * s, y: 170 * s, width: 250 * s, height: 250 * s)
    NSGraphicsContext.saveGraphicsState()
    let badgeShadow = NSShadow(); badgeShadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
    badgeShadow.shadowBlurRadius = 18 * s; badgeShadow.shadowOffset = NSSize(width: 0, height: -6 * s); badgeShadow.set()
    NSColor(calibratedRed: 0.16, green: 0.48, blue: 1.0, alpha: 1).setFill(); NSBezierPath(ovalIn: badge).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: NSColor(calibratedRed: 0.30, green: 0.62, blue: 1.0, alpha: 1),
               ending: NSColor(calibratedRed: 0.10, green: 0.40, blue: 0.95, alpha: 1))!.draw(in: NSBezierPath(ovalIn: badge), angle: -90)
    NSColor.white.setFill()
    let bar = 36 * s, arm = 140 * s
    NSBezierPath(roundedRect: NSRect(x: badge.midX - arm / 2, y: badge.midY - bar / 2, width: arm, height: bar), xRadius: bar / 2, yRadius: bar / 2).fill()
    NSBezierPath(roundedRect: NSRect(x: badge.midX - bar / 2, y: badge.midY - arm / 2, width: bar, height: arm), xRadius: bar / 2, yRadius: bar / 2).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try draw(size: CGFloat(base * scale)).representation(using: .png, properties: [:])!
            .write(to: iconset.appendingPathComponent(name))
    }
}
let out = root.appendingPathComponent("Resources/AppIcon.icns")
let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconset.path, "-o", out.path]
try task.run(); task.waitUntilExit()
print(task.terminationStatus == 0 ? "Wrote \(out.path)" : "iconutil failed")
