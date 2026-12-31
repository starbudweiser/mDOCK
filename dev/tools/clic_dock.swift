// Essai réel : clique sur un dossier du Dock quand personne n'utilise la souris, vérifie le panneau de mDOCK, puis rend le pointeur.
// Usage : clic_dock <dossier> <capture.png> [clic|appui|glisse]   (attend 12 s d'inactivité, 45 s au plus)
import AppKit
let name = CommandLine.arguments[1], shot = CommandLine.arguments[2], mode = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "clic"
func idle() -> Double { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) }
let limit = Date().addingTimeInterval(45)
while idle() < 12 { if Date() > limit { print("Mac utilisé : essai remis"); exit(2) }; usleep(300_000) }
let dock = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")[0].processIdentifier)
func at(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
var frame = CGRect.zero
for l in at(dock, "AXChildren") as? [AXUIElement] ?? [] { for i in at(l, "AXChildren") as? [AXUIElement] ?? [] where at(i, "AXTitle") as? String == name {
  AXValueGetValue(at(i, "AXPosition") as! AXValue, .cgPoint, &frame.origin); AXValueGetValue(at(i, "AXSize") as! AXValue, .cgSize, &frame.size) } }
guard frame.width > 0 else { print("dossier absent"); exit(1) }
let p = CGPoint(x: frame.midX, y: frame.midY), home = CGEvent(source: nil)!.location
func post(_ t: CGEventType, _ q: CGPoint) { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: q, mouseButton: .left)!.post(tap: .cghidEventTap) }
func windows(_ owner: String) -> [CGRect] {
  (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]).filter { ($0[kCGWindowOwnerName as String] as? String)?.hasPrefix(owner) == true && ($0[kCGWindowLayer as String] as? Int ?? 0) > 20 && ($0[kCGWindowLayer as String] as? Int ?? 0) < 1000 }
    .compactMap { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary) }.filter { $0.height > 60 }
}
func menus() -> [String] { (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]).filter { $0[kCGWindowOwnerName as String] as? String == "Dock" }.map { "\($0[kCGWindowLayer as String]!) \(CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary)!)" } }
func front() -> String { NSWorkspace.shared.frontmostApplication?.localizedName ?? "?" }
let before = front(), dockBefore = menus()
switch mode {
case "appui":
  post(.leftMouseDown, p); usleep(2_000_000)
  print("fenêtres du Dock apparues pendant l'appui :", menus().filter { !dockBefore.contains($0) }, "| panneau mDOCK :", windows("mDOCK").count)
  let c = Process(); c.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); c.arguments = ["-x", "-R", "\(Int(p.x) - 300),\(Int(p.y) - 420),600,460", shot]; try? c.run(); c.waitUntilExit()
  post(.leftMouseUp, p)
  usleep(200_000)
  for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: d)!.post(tap: .cghidEventTap) }
default:
  let t = Date(); post(.leftMouseDown, p); usleep(40_000); post(.leftMouseUp, p)
  while windows("mDOCK").isEmpty, Date().timeIntervalSince(t) < 1.5 { usleep(5_000) }
  let w = windows("mDOCK"); print(String(format: "panneau visible %.0f ms après le début du clic :", Date().timeIntervalSince(t) * 1000), w.first ?? "aucun")
  CGWarpMouseCursorPosition(home); usleep(1_000_000)
  if let r = w.first { let c = Process(); c.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); c.arguments = ["-x", "-R", "\(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(1440 - r.minY))", shot]; try? c.run(); c.waitUntilExit() }
  print("appli au premier plan inchangée :", before == front(), "(\(before))")
  post(.leftMouseDown, p); usleep(40_000); post(.leftMouseUp, p); usleep(700_000)
  print("fermé au second clic :", windows("mDOCK").isEmpty)
}
CGWarpMouseCursorPosition(home)
