// Essai réel : déplace le Dock (gauche, droite, masqué), clique sur un dossier, mesure le panneau de mDOCK, puis rend le Dock et le pointeur.
// Usage : dock_cote <dossier du Dock> <dossier des captures> <essai>…   essais : left right bottom left+hide right+hide bottom+hide
// Attend 12 s d'inactivité (45 s au plus). Le Dock est remis comme avant dans tous les cas, interruption comprise.
import AppKit
let name = CommandLine.arguments[1], out = CommandLine.arguments[2], runs = Array(CommandLine.arguments.dropFirst(3))
setvbuf(stdout, nil, _IONBF, 0)
func idle() -> Double { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) }
let limit = Date().addingTimeInterval(45)
while idle() < 12 { if Date() > limit { print("Mac utilisé : essai remis"); exit(2) }; usleep(300_000) }
@discardableResult func script(_ s: String) -> String {
  let p = Process(), o = Pipe(); p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript"); p.arguments = ["-e", "tell application \"System Events\" to tell dock preferences to " + s]; p.standardOutput = o
  try! p.run(); p.waitUntilExit(); return String(decoding: o.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines) }
let edge0 = script("return screen edge as text"), hide0 = script("return autohide")
/// Un réglage à la fois, relu jusqu'à ce qu'il tienne : posés ensemble, le Dock n'en garde parfois qu'un.
@discardableResult func setDock(_ edge: String, _ hide: String) -> Bool {
  for _ in 0..<6 {
    if script("return screen edge as text") != edge { script("set screen edge to \(edge)"); usleep(700_000) }
    if script("return autohide") != hide { script("set autohide to \(hide)"); usleep(700_000) }
    if script("return {screen edge as text, autohide}") == "\(edge), \(hide)" { return true }
  }
  return false }
func restore() { if !setDock(edge0, hide0) { print("ATTENTION : Dock non rendu, à remettre à la main : \(edge0), masqué \(hide0)") } }
for s in [SIGINT, SIGTERM, SIGHUP] { signal(s) { _ in slideBack(); restore(); exit(3) } }
let home = CGEvent(source: nil)!.location
func post(_ t: CGEventType, _ q: CGPoint) { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: q, mouseButton: .left).map { $0.flags = []; $0.post(tap: .cghidEventTap) } }
func click(_ p: CGPoint) { post(.leftMouseDown, p); usleep(40_000); post(.leftMouseUp, p) }
func at(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
func icon() -> CGRect {
  let dock = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")[0].processIdentifier)
  for l in at(dock, "AXChildren") as? [AXUIElement] ?? [] { for i in at(l, "AXChildren") as? [AXUIElement] ?? [] where at(i, "AXTitle") as? String == name {
    var r = CGRect.zero; AXValueGetValue(at(i, "AXPosition") as! AXValue, .cgPoint, &r.origin); AXValueGetValue(at(i, "AXSize") as! AXValue, .cgSize, &r.size); return r } }
  return .zero }
func panel() -> CGRect? { (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]).filter { $0[kCGWindowOwnerName as String] as? String == "mDOCK" && (21..<1000).contains($0[kCGWindowLayer as String] as? Int ?? 0) }
  .compactMap { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary) }.first { $0.height > 60 } }
var n: UInt32 = 0; CGGetActiveDisplayList(0, nil, &n); var ids = [CGDirectDisplayID](repeating: 0, count: Int(n)); CGGetActiveDisplayList(n, &ids, &n)
let screens = ids.map(CGDisplayBounds)
/// Fait sortir un Dock masqué : le pointeur glisse jusqu'au bord, à hauteur de l'icône.
func reveal(_ edge: String, _ near: CGRect) -> CGRect {
  let s = screens.min { a, b in hypot(a.midX - near.midX, a.midY - near.midY) < hypot(b.midX - near.midX, b.midY - near.midY) }!
  let host = screens.first { $0.insetBy(dx: -200, dy: -200).contains(CGPoint(x: near.midX, y: near.midY)) } ?? s
  let y = min(max(near.midY, host.minY + 2), host.maxY - 2), x = min(max(near.midX, host.minX + 2), host.maxX - 2)
  for k in stride(from: 60.0, through: 0, by: -4) { post(.mouseMoved, edge == "left" ? CGPoint(x: host.minX + k, y: y) : edge == "right" ? CGPoint(x: host.maxX - 1 - k, y: y) : CGPoint(x: x, y: host.maxY - 1 - k)); usleep(8_000) }
  // Pousser contre le bord : c'est le mouvement, pas la position, qui fait sortir le Dock. Au-dessus d'un plein écran, il faut s'y reprendre à deux fois.
  let dx = edge == "left" ? -1.0 : edge == "right" ? 1.0 : 0, dy = edge == "bottom" ? 1.0 : 0
  let wall = edge == "left" ? CGPoint(x: host.minX, y: y) : edge == "right" ? CGPoint(x: host.maxX - 0.01, y: y) : CGPoint(x: x, y: host.maxY - 0.01)
  func push(_ back: Double, _ n: Int) {
    for k in stride(from: back, through: 0, by: -10) { let e = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: wall.x - dx * k, y: wall.y - dy * k), mouseButton: .left)!
      e.setIntegerValueField(.mouseEventDeltaX, value: Int64(dx * 10)); e.setIntegerValueField(.mouseEventDeltaY, value: Int64(dy * 10)); e.post(tap: .cghidEventTap); usleep(8_000) }
    for _ in 0..<n { let e = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: wall, mouseButton: .left)!
      e.setIntegerValueField(.mouseEventDeltaX, value: Int64(dx * 25)); e.setIntegerValueField(.mouseEventDeltaY, value: Int64(dy * 25)); e.post(tap: .cghidEventTap); usleep(10_000) }
  }
  for _ in 0..<4 { push(120, 30); usleep(450_000); let r = icon(); if host.contains(r) { break } }
  var last = CGRect.zero; for _ in 0..<40 { usleep(50_000); let r = icon(); if r == last, host.contains(r) { return r }; last = r }
  return last }
/// Appli en plein écran sur cet écran : son nom, sinon rien.
func full(_ s: CGRect) -> String? { (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]).first { $0[kCGWindowLayer as String] as? Int == 0 && CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary)! == s }?[kCGWindowOwnerName as String] as? String }
/// Change d'espace sur l'écran donné (⌃← ou ⌃→), pointeur posé dessus.
func slide(_ s: CGRect, right: Bool) {
  post(.mouseMoved, CGPoint(x: s.midX, y: s.midY)); usleep(200_000)
  for d in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: right ? 124 : 123, keyDown: d)!; e.flags = [.maskControl, .maskSecondaryFn, .maskNumericPad]; e.post(tap: .cghidEventTap); usleep(40_000) }
  // Sans ce relâchement, ⌃ reste tenue pour tout le Mac et le clic suivant devient un ⌃-clic.
  let up = CGEvent(keyboardEventSource: nil, virtualKey: 59, keyDown: false)!; up.flags = []; up.post(tap: .cghidEventTap)
  usleep(1_300_000) }
var slid: (screen: CGRect, app: String, steps: Int)?
func slideBack() { guard let k = slid else { return }; for _ in 0..<k.steps { slide(k.screen, right: true) }; print("espace rendu :", full(k.screen) == k.app ? "\(k.app) de nouveau en plein écran" : "À VÉRIFIER, \(k.app) n'est pas revenu"); slid = nil }
var bad = 0
for run in runs {
  let edge = String(run.split(separator: "+")[0]), hide = run.hasSuffix("+hide")
  guard setDock(edge, String(hide)) else { print("\(run) : réglage du Dock refusé"); bad += 1; continue }
  usleep(1_200_000)
  var r = icon(), covered = false
  if hide { r = reveal(edge, r) } else if !screens.contains(where: { $0.contains(CGPoint(x: r.midX, y: r.midY)) }) { covered = true
    let s = screens.first { $0.insetBy(dx: -200, dy: -200).contains(CGPoint(x: r.midX, y: r.midY)) && !$0.contains(CGPoint(x: screens[0].midX, y: screens[0].midY)) } ?? screens[0]
    if let app = full(s) { for k in 1...4 { slide(s, right: false); slid = (s, app, k); if full(s) == nil { break } }; usleep(600_000); r = icon(); covered = !s.contains(r) }
    if covered { r = reveal(edge, r) } }     // appli en plein écran : Dock caché d'office
  func ahead() -> pid_t? { (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]).first { $0[kCGWindowLayer as String] as? Int == 0 }?[kCGWindowOwnerPID as String] as? pid_t }
  let front = ahead(), c = CGPoint(x: r.midX, y: r.midY), t = Date(); click(c)      // lu après les changements d'espace
  while panel() == nil, Date().timeIntervalSince(t) < 1.5 { usleep(5_000) }
  let ms = Date().timeIntervalSince(t) * 1000; usleep(500_000)
  guard let p = panel(), let scr = screens.first(where: { $0.contains(c) }) else { print("\(run) : ÉCHEC, aucun panneau (icône \(r))"); bad += 1
    let dock = AXUIElementCreateApplication(NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")[0].processIdentifier); var hit: AXUIElement?
    let err = AXUIElementCopyElementAtPosition(dock, Float(c.x), Float(c.y), &hit)
    print("  sous le clic \(c) :", err.rawValue, hit.flatMap { at($0, "AXTitle") as? String } ?? "rien", hit.flatMap { at($0, "AXSubrole") as? String } ?? "", "pointeur :", CGEvent(source: nil)!.location)
    for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where ["Dock", "mDOCK"].contains(w[kCGWindowOwnerName as String] as? String ?? "") { print("  fenêtre", w[kCGWindowOwnerName as String]!, w[kCGWindowLayer as String]!, CGRect(dictionaryRepresentation: w[kCGWindowBounds as String] as! CFDictionary)!) }
    let k = Process(); k.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); k.arguments = ["-x", "-R", "\(Int(r.midX) - 1000),\(Int(r.midY) - 500),1060,1000", "\(out)/echec-\(run).png"]; try? k.run(); k.waitUntilExit()
    for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: d)!.post(tap: .cghidEventTap) }
    continue }
  post(.mouseMoved, CGPoint(x: p.midX, y: p.midY)); usleep(1_600_000)
  let stays = panel() == p, all = p.union(r).insetBy(dx: -30, dy: -30).intersection(scr)
  let cap = Process(); cap.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); cap.arguments = ["-x", "-R", "\(Int(all.minX)),\(Int(all.minY)),\(Int(all.width)),\(Int(all.height))", "\(out)/dock-\(run).png"]; try? cap.run(); cap.waitUntilExit()
  let same = front == ahead()
  if hide || covered { r = reveal(edge, r) }
  click(CGPoint(x: r.midX, y: r.midY)); usleep(800_000); let closed = panel() == nil
  let good = scr.contains(p) && stays && closed && same; if !good { bad += 1 }
  print("\(run) : \(good ? "bon" : "À VOIR")  \(Int(ms)) ms  icône \(r.integral)  panneau \(p)  dans l'écran:\(scr.contains(p)) reste ouvert:\(stays) fermé au second clic:\(closed) premier plan gardé:\(same)\(covered ? " (au-dessus d'un plein écran)" : "")")
  if !closed { for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: d)!.post(tap: .cghidEventTap) } }
}
slideBack(); restore(); usleep(800_000); CGWarpMouseCursorPosition(home)
print("Dock rendu :", script("return {screen edge as text, autohide}"), "| avant :", edge0, hide0)
exit(bad == 0 ? 0 : 1)
