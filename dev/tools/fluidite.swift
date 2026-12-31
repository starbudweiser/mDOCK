// Mesure des images réellement affichées pendant les animations de mDOCK (ScreenCaptureKit, une image par rafraîchissement).
// Usage : fluidite <écran : 0, 1…> <appli mDOCK DEV.app> <dossier> <x,y,l,h de l'icône> <x,y,l,h observés>
// D'abord un témoin : une vue de la taille du panneau animée par Core Animation, sans rien d'autre. mDOCK doit faire aussi bien.
import AppKit
import ScreenCaptureKit
let arg = CommandLine.arguments, nums = { (s: String) in s.split(separator: ",").compactMap { Double($0) } }
let screen = NSScreen.screens[Int(arg[1])!], id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! CGDirectDisplayID
let hz = Double(screen.maximumFramesPerSecond), period = 1000 / hz, w = nums(arg[5]), look = CGRect(x: w[0], y: w[1], width: w[2], height: w[3])
setvbuf(stdout, nil, _IOLBF, 0)
var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
final class Eye: NSObject, SCStreamOutput, @unchecked Sendable {
  var times: [Double] = []; let q = DispatchQueue(label: "images", qos: .userInteractive)
  func stream(_ s: SCStream, didOutputSampleBuffer b: CMSampleBuffer, of t: SCStreamOutputType) {
    guard let a = (CMSampleBufferGetSampleAttachmentsArray(b, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]])?.first, a[.status] as? Int == SCFrameStatus.complete.rawValue, let d = a[.displayTime] as? UInt64 else { return }
    times.append(Double(d) * Double(tb.numer) / Double(tb.denom) / 1e9)
  }
  func between(_ a: Double, _ b: Double) -> [Double] { q.sync { times.filter { $0 >= a && $0 <= b } } }
}
/// Pendant les 250 premières ms de mouvement, quand chaque rafraîchissement déplace l'image : la suite ralentit et ne redessine plus à chaque fois.
nonisolated(unsafe) var sums: [String: [(kept: Int, lost: Int, worst: Double)]] = [:]
func quick(_ name: String, _ f: [Double]) {
  guard let a = f.first else { return }
  let h = f.filter { $0 <= a + 0.25 }, g = zip(h.dropFirst(), h).map { ($0 - $1) * 1000 }; guard !g.isEmpty else { return }
  sums[name, default: []].append((g.count, g.reduce(0) { $0 + max(0, Int(($1 / period).rounded()) - 1) }, g.max()!))
}
func report(_ name: String, _ f: [Double], _ span: Double, _ extra: String = "") {
  guard f.count > 2 else { print(name, ": trop peu d'images (\(f.count))"); return }
  let g = zip(f.dropFirst(), f).map { ($0 - $1) * 1000 }, late = g.filter { $0 > period * 1.5 }, lost = late.reduce(0) { $0 + ($1 / period).rounded() - 1 }
  print(String(format: "%@ : %d images en %.0f ms, soit %.0f i/s, écart médian %.2f ms, le plus long %.1f ms, images manquées %.0f (%.0f %%)%@", name.padding(toLength: 11, withPad: " ", startingAt: 0), f.count, (f.last! - f[0]) * 1000,
    Double(f.count - 1) / (f.last! - f[0]), g.sorted()[g.count / 2], g.max()!, lost, 100 * lost / (lost + Double(g.count)), extra))
}
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
Task { @MainActor in
  let c = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true), d = c.displays.first { $0.displayID == id }!, o = SCStreamConfiguration()
  o.sourceRect = look.offsetBy(dx: -CGDisplayBounds(id).minX, dy: -CGDisplayBounds(id).minY); o.width = Int(look.width / 2); o.height = Int(look.height / 2)      // demi-taille : on compte les images, on ne les lit pas
  o.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(hz * 2)); o.queueDepth = 8; o.showsCursor = false; o.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
  let eye = Eye(), s = SCStream(filter: SCContentFilter(display: d, excludingWindows: []), configuration: o, delegate: nil)
  try s.addStreamOutput(eye, type: .screen, sampleHandlerQueue: eye.q); try await s.startCapture()
  print("écran \(screen.localizedName), \(Int(hz)) Hz, une image toutes les \(String(format: "%.2f", period)) ms")
  let top = NSScreen.screens[0].frame.maxY
  let win = NSWindow(contentRect: NSRect(x: look.midX - 360, y: top - look.midY - 250, width: 720, height: 500), styleMask: .borderless, backing: .buffered, defer: false)
  win.isOpaque = false; win.backgroundColor = .clear; win.level = .popUpMenu; win.ignoresMouseEvents = true; win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]; win.contentView!.wantsLayer = true
  let box = CALayer(); box.frame = CGRect(x: 60, y: 60, width: 600, height: 380); box.cornerRadius = 10; box.backgroundColor = NSColor.darkGray.cgColor; win.contentView!.layer!.addSublayer(box); win.orderFrontRegardless()
  try await Task.sleep(nanoseconds: 700_000_000)
  for k in 1...6 { let a = CAAnimationGroup(), z = CABasicAnimation(keyPath: "transform"), o = CAKeyframeAnimation(keyPath: "opacity"); a.duration = 0.42       // même mouvement que l'ouverture de mDOCK
    z.fromValue = CATransform3DConcat(CATransform3DMakeScale(0.09, 0.1, 1), CATransform3DMakeTranslation(400, 0, 0)); z.toValue = CATransform3DIdentity; z.duration = 0.42; z.timingFunction = CAMediaTimingFunction(controlPoints: 0.3, 1.07, 0.3, 1)
    o.values = [0, 1, 1]; o.keyTimes = [0, 0.35, 1]; o.duration = 0.42; a.animations = [z, o]; let t = CACurrentMediaTime(); box.add(a, forKey: "t"); CATransaction.flush()
    try await Task.sleep(nanoseconds: 700_000_000); _ = k; quick("témoin", eye.between(t, t + 0.42)) }
  win.orderOut(nil)
  let quiet = CACurrentMediaTime(); try await Task.sleep(nanoseconds: 1_000_000_000); print("au repos, l'écran change \(eye.between(quiet, quiet + 1).count) fois par seconde dans la zone")
  let p = Process(), out = Pipe(); p.executableURL = URL(fileURLWithPath: arg[2] + "/Contents/MacOS/mDOCK"); p.arguments = ["--smooth", arg[3], arg[4]]; p.standardOutput = out; p.standardError = FileHandle.nullDevice
  try p.run(); let text = await Task.detached { String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self) }.value
  try await Task.sleep(nanoseconds: 200_000_000)
  for l in text.split(separator: "\n") { let v = l.split(separator: " "); guard v.count == 4, let a = Double(v[1]), let b = Double(v[2]) else { print(l); continue }; let f = eye.between(a, b)
    quick(String(v[0]), f); if arg.contains("--detail") { report(String(v[0]), f, b - a, String(format: ", préparation %@ ms, première image %.0f ms", String(v[3]), ((f.first ?? a) - a) * 1000)) } }
  for (n, r) in sums.sorted(by: { $0.key == "témoin" || $1.key != "témoin" && $0.key < $1.key }) { let k = r.reduce(0) { $0 + $1.kept }, l = r.reduce(0) { $0 + $1.lost }
    print(String(format: "%@ %3d %% des images affichées, plus long écart %.1f ms  (%d essais, meilleur %d %%)", n.padding(toLength: 10, withPad: " ", startingAt: 0), 100 * k / (k + l), r.map(\.worst).max()!, r.count, r.map { 100 * $0.kept / ($0.kept + $0.lost) }.max()!)) }
  try await s.stopCapture(); exit(0)
}
app.run()
