// Essai réel : tient un fichier au-dessus d'un dossier du Dock (0,6 s), vérifie que mDOCK s'ouvre, puis lâche hors des applis.
// Usage : glisse_fichier <dossier> <fichier> <capture.png>   (attend 12 s d'inactivité, 45 s au plus)
import AppKit
let name = CommandLine.arguments[1], file = URL(fileURLWithPath: CommandLine.arguments[2]), shot = CommandLine.arguments[3]
func idle() -> Double { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) }
let limit = Date().addingTimeInterval(45)
while idle() < 12 { if Date() > limit { print("Mac utilisé : essai remis"); exit(2) }; usleep(300_000) }
final class Source: NSView, NSDraggingSource {
  func draggingSession(_ s: NSDraggingSession, sourceOperationMaskFor c: NSDraggingContext) -> NSDragOperation { .copy }
  override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
  override func mouseDown(with e: NSEvent) {}
  var started = false
  override func mouseDragged(with e: NSEvent) { guard !started else { return }; started = true; let d = NSDraggingItem(pasteboardWriter: file as NSURL); d.setDraggingFrame(bounds, contents: NSImage(named: NSImage.multipleDocumentsName)); beginDraggingSession(with: [d], event: e, source: self) }
}
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
let dock = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")[0].processIdentifier)
func at(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
var f = CGRect.zero
for l in at(dock, "AXChildren") as? [AXUIElement] ?? [] { for i in at(l, "AXChildren") as? [AXUIElement] ?? [] where at(i, "AXTitle") as? String == name { AXValueGetValue(at(i, "AXPosition") as! AXValue, .cgPoint, &f.origin); AXValueGetValue(at(i, "AXSize") as! AXValue, .cgSize, &f.size) } }
let home = CGEvent(source: nil)!.location, top = NSScreen.screens[0].frame.maxY, a = CGPoint(x: f.midX - 700, y: f.minY - 200), b = CGPoint(x: f.midX, y: f.midY)
let w = NSPanel(contentRect: NSRect(x: a.x - 24, y: top - a.y - 24, width: 48, height: 48), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
w.level = .statusBar; w.backgroundColor = .gray; w.contentView = Source(); w.orderFrontRegardless()
func post(_ t: CGEventType, _ q: CGPoint) { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: q, mouseButton: .left)!.post(tap: .cghidEventTap) }
func panel() -> CGRect? { (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]).filter { ($0[kCGWindowOwnerName as String] as? String)?.hasPrefix("mDOCK") == true }.compactMap { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary) }.first { $0.height > 100 } }
func go(_ from: CGPoint, _ to: CGPoint, _ n: Int) { for i in 1...n { let t = CGFloat(i) / CGFloat(n); post(.leftMouseDragged, CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)); usleep(8_000) } }
DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) {
  post(.leftMouseDown, a); usleep(60_000); go(a, b, 60); usleep(700_000)
  let r = panel(); print("panneau ouvert par le fichier :", r.map { "\($0)" } ?? "non")
  if let r {
    let c = CGPoint(x: r.midX + 100, y: r.midY - 60); go(b, c, 30); usleep(600_000)
    let s = Process(); s.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); s.arguments = ["-x", "-C", "-R", "\(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(1440 - r.minY))", shot]; try? s.run(); s.waitUntilExit()
    let d = CGPoint(x: r.midX, y: r.minY + 60); go(c, d, 10)         // en-tête : aucun dépôt possible
    post(.leftMouseUp, d)
  } else { go(b, a, 30); post(.leftMouseUp, a) }
  usleep(1_500_000); print("panneau fermé après l'abandon :", panel() == nil); print("fichier intact :", FileManager.default.fileExists(atPath: file.path))
  CGWarpMouseCursorPosition(home); exit(0)
}
app.run()
