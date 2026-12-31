// Icône de mDOCK : carré arrondi en aplat cyan pastel, panneau à tiroirs posé sur un Dock. Ni ombre, ni contour, ni dégradé.
import AppKit
let out = CommandLine.arguments[1]
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
let g = NSGraphicsContext(bitmapImageRep: rep)!; NSGraphicsContext.current = g
g.cgContext.translateBy(x: 0, y: 1024); g.cgContext.scaleBy(x: 1, y: -1)
let paper = NSColor(srgbRed: 0x98/255, green: 0xd8/255, blue: 0xe3/255, alpha: 1), ink = NSColor(srgbRed: 0x12/255, green: 0x43/255, blue: 0x4d/255, alpha: 1), cream = NSColor(srgbRed: 0xf7/255, green: 0xf1/255, blue: 0xe3/255, alpha: 1)
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ c: NSColor) { c.setFill(); NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r).fill() }
box(100, 100, 824, 824, 186, paper)
// panneau : trois thèmes à gauche, le premier choisi ; trois applis à droite
box(272, 232, 480, 344, 52, ink)
for (i, y) in [CGFloat(290), 380, 470].enumerated() { box(320, y, 104, 48, 18, i == 0 ? cream : paper); box(472, y, 232, 48, 18, i == 0 ? cream : paper.withAlphaComponent(0.55)) }
// Dock : trois icônes, celle du dossier ouvert en clair
box(192, 632, 640, 164, 52, ink)
for (i, x) in [CGFloat(248), 380, 512, 644].enumerated() { box(x + 14, 668, 104, 92, 24, i == 1 ? cream : paper) }
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
