// Run with swift rebuild.swift on macOS. No screen access or display tools.
import AppKit
import CoreImage
import CoreText
import ImageIO

let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
let ci = CIContext(options: [.workingColorSpace: srgb, .useSoftwareRenderer: true])
func downsample(_ name: String) -> [UInt8] {
  let source = folder.appendingPathComponent("sources/\(name).png")
  guard let input = CIImage(contentsOf: source),
    input.extent.size == CGSize(width: 1440, height: 960)
  else { fatalError("Expected the supplied 1440 × 960 chart at \(source.path)") }
  let output = input.clampedToExtent().applyingFilter(
    "CILanczosScaleTransform",
    parameters: ["inputScale": 2.0 / 3.0, "inputAspectRatio": 1.0])
  var pixels = [UInt8](repeating: 0, count: 960 * 640 * 4)
  ci.render(
    output, toBitmap: &pixels, rowBytes: 960 * 4,
    bounds: CGRect(x: 0, y: 0, width: 960, height: 640),
    format: .RGBA8, colorSpace: srgb)
  // The first row is the top of the test chart. Check both backgrounds.
  precondition(pixels[(20 * 960 + 900) * 4] == 0 && pixels[(180 * 960 + 900) * 4] == 255)
  return pixels
}
let W = 1792
let H = 536
let info = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
let ctx = CGContext(
  data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
  space: srgb, bitmapInfo: info)!
func color(_ h: Int) -> CGColor {
  let v = [(h >> 16) & 255, (h >> 8) & 255, h & 255].map { CGFloat($0) / 255 } + [1]
  return CGColor(colorSpace: srgb, components: v)!
}
func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> CGRect {
  CGRect(x: x, y: H - y - h, width: w, height: h)
}
func block(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ rgb: Int, _ r: CGFloat = 0) {
  ctx.setFillColor(color(rgb))
  ctx.addPath(
    CGPath(roundedRect: rect(x, y, w, h), cornerWidth: r, cornerHeight: r, transform: nil))
  ctx.fillPath()
}
func label(
  _ s: String, _ x: Int, _ baseline: Int, _ size: CGFloat, _ weight: NSFont.Weight,
  _ rgb: Int, _ tracking: CGFloat = 0, _ right: Bool = false
) {
  let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: size, weight: weight),
    .foregroundColor: NSColor(cgColor: color(rgb))!, .kern: tracking,
  ]
  let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
  let length = CTLineGetTypographicBounds(line, nil, nil, nil)
  ctx.textPosition = CGPoint(x: CGFloat(x) - (right ? length : 0), y: CGFloat(H - baseline))
  CTLineDraw(line, ctx)
}
ctx.clear(CGRect(x: 0, y: 0, width: W, height: H))
block(0, 0, W, H, 0x344052, 30)
block(2, 2, W - 4, H - 4, 0x131B27, 28)
block(16, 100, W - 32, 352, 0xffffff, 14)
block(16, 276, W - 32, 176, 0x000000, 14)
block(16, 276, W - 32, 20, 0x000000)
block(895, 100, 2, 176, 0xdbe0e6)
block(895, 276, 2, 176, 0x262e3a)
for c in 0...1 {
  let x = 52 + c * 880
  let ink = c == 0 ? 0x96a4b6 : 0x54e0c7
  block(x, 42, 22, 22, ink, 11)
  if c == 0 { block(x + 4, 46, 14, 14, 0x131B27, 7) }
  label(c == 0 ? "Standard HiDPI" : "QHDSharp", x + 42, 65, 36, .semibold, 0xf2f6fa)
  label(c == 0 ? "BEFORE" : "AFTER", x + 808, 62, 24, .semibold, ink, 1.5, true)
}
label("DOWNSCALE SIMULATION", 52, 506, 23, .semibold, 0xadbacb, 1.6)
label(
  "13 pt  /  11 pt      ·      2× HiDPI     →     1440p", 1740, 507, 26, .medium, 0xbac5d2, 0, true)
ctx.flush()
// Copy corresponding upper-left crops from both simulated outputs. Each
// source pixel is repeated in a 2x2 block solely for packaging at 2x density.
// No redraw, extra sharpening, contrast adjustment or interpolation here.
let dst = ctx.data!.assumingMemoryBound(to: UInt8.self)
for (column, file) in ["base", "final"].enumerated() {
  let src = downsample(file)
  for theme in 0...1 {
    for row in 0...1 {
      let sx = 23
      let sy = 90 + row * 40 + (theme == 0 ? 160 : 0)
      let tx = 44 + column * 880
      let ty = 120 + theme * 176 + row * 76
      for y in 0..<27 {
        for x in 0..<((row == 0 ? 434 : 377) - sx) {
          let i = ((sy + y) * 960 + sx + x) * 4
          precondition(src[i + 3] == 255)
          for v in 0...1 {
            let j = ((ty + 2 * y + v) * W + tx + 2 * x) * 4
            for ch in 0...3 {
              dst[j + ch] = src[i + ch]
              dst[j + 4 + ch] = src[i + ch]
            }
          }
        }
      }
    }
  }
}
let file = folder.appendingPathComponent("comparison.png")
let out = CGImageDestinationCreateWithURL(file as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
precondition(CGImageDestinationFinalize(out))

// Pixel diagram of the 11 pt 目 on white. Use the same samples as the preview.
// Gray levels come from the red channel of this neutral sRGB chart.
func writeGlyphDiagram() throws {
  var xml = """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 792 324" width="792" height="324">
    <title>11 pt 目 before and after sharpening, with two 8-bit gray values marked</title>
    <rect width="792" height="324" rx="12" fill="#f5f6f7"/>
    <path d="M396 20V304" stroke="#d7dce0"/>
    <g fill="#192635" font-family="Helvetica Neue, Arial, sans-serif" font-size="18" font-weight="bold">
    """
  for (column, image) in ["base", "final"].enumerated() {
    let pixels = downsample(image)
    let origin = 32 + column * 396
    let heading = column == 0 ? "HiDPI" : "QHDSharp"
    xml += "\n<text x=\"\(origin)\" y=\"33\">\(heading)</text>\n"
    xml += "<g shape-rendering=\"crispEdges\">\n"
    for row in 0..<17 {
      for col in 0..<14 {
        let value = pixels[((297 + row) * 960 + 112 + col) * 4]
        let x = origin + col * 15
        let y = 49 + row * 15
        let color = String(format: "#%02x%02x%02x", value, value, value)
        xml += "<rect x=\"\(x)\" y=\"\(y)\" width=\"15\" height=\"15\" fill=\"\(color)\"/>\n"
      }
    }
    xml += "</g>\n"
    for index in 0...1 {
      let value = pixels[((303 + index) * 960 + 118) * 4]
      let color = index == 0 ? "#b64510" : "#0c638b"
      let y = 139 + index * 15
      let end = 122 + index * 64
      let line =
        "M\(origin + 105) \(y + 7) H\(origin + 215) L\(origin + 238) \(end) H\(origin + 257)"
      xml += """
        <rect x="\(origin + 90)" y="\(y)" width="15" height="15" fill="none" stroke="\(color)" stroke-width="2"/>
        <path d="\(line)" fill="none" stroke="#fff" stroke-width="4"/>
        <path d="\(line)" fill="none" stroke="\(color)" stroke-width="2"/>
        <text x="\(origin + 266)" y="\(end + 7)" fill="\(color)" font-size="23">\(value)</text>
        """
    }
  }
  xml += "\n</g>\n</svg>\n"
  try xml.write(to: folder.appendingPathComponent("glyph.svg"), atomically: true, encoding: .utf8)
}
try writeGlyphDiagram()
