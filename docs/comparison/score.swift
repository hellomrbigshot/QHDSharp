// Run make scores at the repository root. Inputs are 1440 x 960 2x captures.
// Simulate the 960 x 640 output in sRGB.
// All measurements use red on this neutral chart. Coordinates are top-down.
import AppKit
import CoreImage

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ci = CIContext(options: [.workingColorSpace: cs, .useSoftwareRenderer: true])
func read(_ im: CIImage, _ w: Int, _ h: Int) -> [Int] {
  var data = [UInt8](repeating: 0, count: w * h * 4)
  ci.render(
    im, toBitmap: &data, rowBytes: w * 4, bounds: CGRect(x: 0, y: 0, width: w, height: h),
    format: .RGBA8, colorSpace: cs)
  return (0..<w * h).map { i in Int(data[i * 4]) }
}
func load(_ path: String) -> [[Int]] {
  let im = CIImage(contentsOf: URL(fileURLWithPath: path))!
  precondition(im.extent.size == CGSize(width: 1440, height: 960))
  let lanczos = im.clampedToExtent().applyingFilter(
    "CILanczosScaleTransform", parameters: ["inputScale": 2.0 / 3, "inputAspectRatio": 1.0])
  let src = read(im, 1440, 960)
  var area = [Int](repeating: 0, count: 960 * 640)
  for y in 0..<640 {
    for x in 0..<960 {
      // Exact area average: each output cell overlaps two input cells
      // at weights 2:1 or 1:2, independently in x and y.
      let i = (y * 3 / 2) * 1440 + x * 3 / 2
      let a = 2 - x % 2
      let b = 2 - y % 2
      let t = src[i] * a + src[i + 1] * (3 - a)
      let u = src[i + 1440] * a + src[i + 1441] * (3 - a)
      area[y * 960 + x] = (b * t + (3 - b) * u + 4) / 9
    }
  }
  return [read(lanczos, 960, 640), area]
}
func fmt(_ x: Double) -> String { String(format: "%.3f", x) }
let edgeThreshold = Int(ProcessInfo.processInfo.environment["EDGE_THRESHOLD"] ?? "40") ?? 40
precondition((1...255).contains(edgeThreshold))
struct Score {
  var base = 0, signed = 0, count = 0
  var gain: String { base == 0 ? "" : fmt(100 * (Double(signed) / Double(base) - 1)) }
  mutating func pair(_ a: Int, _ b: Int) {
    if abs(a) < edgeThreshold { return }  // baseline-only mask; ignore new faint outlines
    base += abs(a)
    signed += a > 0 ? b : -b
    count += 1
  }
}
struct Region {
  let j: Int, lang: Int, x0: Int, x1: Int
}
var rois = [Region]()
for j in 0..<8 {
  let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: CGFloat(11 + j % 4 * 2))
  ]
  func pos(_ s: String) -> Int {
    Int(((20 + s.size(withAttributes: attrs).width) * 4 / 3).rounded())
  }
  let pre = "清晰度测试   目 昌 字体与图标    "
  let end = pre + "Finder Aa 0123456"
  rois.append(Region(j: j, lang: 0, x0: 24, x1: pos(pre) - 2))
  rois.append(Region(j: j, lang: 1, x0: pos(pre) - 2, x1: pos(end) + 1))
}
func compare(_ path: String, _ filter: String, _ ref: [Int], _ cur: [Int]) {
  var scores = [Score](repeating: Score(), count: 5)
  for r in rois {
    // j=7 is the top row (white text on black), j=0 the bottom text row.
    let top = (7 - r.j) * 40
    let idx = (r.j >= 4 ? 2 : 0) + r.lang
    for y in (top + 1)..<(top + 38) {
      for x in r.x0..<r.x1 {
        let i = y * 960 + x
        for d in [1, 960] {
          let a = ref[i + d] - ref[i]
          let b = cur[i + d] - cur[i]
          scores[idx].pair(a, b)
          scores[4].pair(a, b)
        }
      }
    }
  }
  // Max departure past either plateau, measured on the gray steps only.
  func halo(_ arr: [Int]) -> Int {
    let y = 540 * 960
    var v = 0
    for j in 1...11 {
      let idx = y + 80 * j
      let lo = min(arr[idx - 20], arr[idx + 20])
      let hi = max(arr[idx - 20], arr[idx + 20])
      for k in (idx - 8)..<(idx + 8) { v = max(v, lo - arr[k], arr[k] - hi) }
    }
    return v
  }
  var shift = 0
  for i in 0..<12 {
    let p = 600 * 960 + 40 + 80 * i
    shift = max(shift, abs(cur[p] - ref[p]))
  }
  let name = "\"" + path.replacingOccurrences(of: "\"", with: "\"\"") + "\""
  var row = [name, filter] + scores.map { $0.gain }
  row += [String(scores[4].count), String(halo(cur)), String(halo(cur) - halo(ref)), String(shift)]
  print(row.joined(separator: ","))
}
let files = Array(CommandLine.arguments.dropFirst())
guard !files.isEmpty else { exit(2) }
let ref = load(files[0])
// Verify row order on the black/white backgrounds and calibrated step.
let check = ref[1]
precondition(
  check[20 * 960 + 900] < 4 && check[200 * 960 + 900] > 251 && abs(check[540 * 960 + 40] - 82) < 5
    && abs(check[540 * 960 + 120] - 173) < 5,
  "Expected the original reference image, upright, as the first argument.")
print(
  "file,filter,lightbg_zh_pct,lightbg_en_pct,darkbg_zh_pct,darkbg_en_pct,all_edges_pct,edge_pairs,step_halo_dn,extra_halo_dn,max_patch_delta_dn"
)
for file in files {
  autoreleasepool {
    let cur = load(file)
    for i in 0..<2 { compare(file, ["lanczos", "area"][i], ref[i], cur[i]) }
  }
}
