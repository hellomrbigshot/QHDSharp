import AppKit

let icons = URL(fileURLWithPath: "QHDSharp.iconset")
try FileManager.default.createDirectory(at: icons, withIntermediateDirectories: true)
for s in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = s * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    ctx.cgContext.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let square = NSBezierPath(
      roundedRect: NSRect(x: 94, y: 94, width: 836, height: 836), xRadius: 194, yRadius: 194)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 0, height: -8)
    shadow.shadowBlurRadius = 20
    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    NSColor.systemBlue.setFill()
    square.fill()
    NSGraphicsContext.restoreGraphicsState()
    let grad = NSGradient(colors: [
      NSColor(srgbRed: 0.10, green: 0.77, blue: 0.89, alpha: 1),
      NSColor(srgbRed: 0.04, green: 0.43, blue: 0.85, alpha: 1),
      NSColor(srgbRed: 0.13, green: 0.15, blue: 0.55, alpha: 1),
    ])!
    grad.draw(in: square, angle: -62)
    NSColor.white.withAlphaComponent(.init(0.3)).setStroke()
    square.lineWidth = 4
    square.stroke()
    let lines = NSBezierPath()
    lines.lineCapStyle = .round
    lines.lineJoinStyle = .round
    lines.lineWidth = 44
    for a: CGFloat in [-1, 1] {
      for b: CGFloat in [-1, 1] {
        lines.move(to: NSPoint(x: 512 + 250 * a, y: 512 + 154 * b))
        lines.line(to: NSPoint(x: 512 + 250 * a, y: 512 + 196 * b))
        lines.curve(
          to: NSPoint(x: 512 + 196 * a, y: 512 + 250 * b),
          controlPoint1: NSPoint(x: 512 + 250 * a, y: 512 + 232 * b),
          controlPoint2: NSPoint(x: 512 + 232 * a, y: 512 + 250 * b))
        lines.line(to: NSPoint(x: 512 + 154 * a, y: 512 + 250 * b))
      }
    }
    NSColor.white.setStroke()
    lines.stroke()
    let text = NSBezierPath()
    text.lineCapStyle = .round
    text.lineWidth = 48
    for (i, y) in [607, 512, 417].enumerated() {
      text.move(to: NSPoint(x: 366, y: y))
      text.line(to: NSPoint(x: i == 2 ? 554 : 658, y: y))
    }
    NSColor.white.setStroke()
    text.stroke()
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(s)x\(s)" + (scale == 1 ? "" : "@2x") + ".png"
    try rep.representation(using: .png, properties: [:])!.write(
      to: icons.appendingPathComponent(name))
  }
}
