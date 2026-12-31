// mDOCK — éléments du panneau : tuile (icône et nom), ligne (icône, nom, description), thème.
import AppKit

class Cell: NSView {
    let look: Look
    let item: Item?
    var action: ((Cell, CGPoint) -> Void)?
    var hovered = false { didSet { if hovered != oldValue { tint() } } }
    var picked = false { didSet { if picked != oldValue { tint() } } }
    var hoverTint: Bool { true }

    init(_ frame: CGRect, _ look: Look, _ item: Item?) {
        self.look = look; self.item = item
        super.init(frame: frame)
        // Ni masque ni opacité de groupe : à 240 Hz, la carte graphique les recalculerait pour chaque élément à chaque image.
        wantsLayer = true; layer?.cornerRadius = look.rTile; layer?.allowsGroupOpacity = false
        setAccessibilityElement(true); setAccessibilityRole(.button)
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func tint() {
        guard let l = layer else { return }
        let c = picked ? look.selected.cgColor : hovered && hoverTint ? look.fill.cgColor : NSColor.clear.cgColor, from = l.presentation()?.backgroundColor ?? l.backgroundColor
        l.backgroundColor = c; light(picked || hovered)
        if Motion.isOn { let a = CABasicAnimation(keyPath: "backgroundColor"); a.fromValue = from ?? NSColor.clear.cgColor; a.toValue = c; a.duration = 0.13; l.add(a, forKey: "teinte") }
    }
    /// Texte secondaire éclairci sur un fond de sélection, pour rester lisible.
    func light(_ on: Bool) {}
    func add(_ image: CGImage?, _ r: CGRect) { layer?.addSublayer(.picture(image, r, look.scale)) }
    func dot(_ r: CGRect) { let d = CALayer(); d.frame = r; d.cornerRadius = r.width / 2; d.backgroundColor = look.running.cgColor; layer?.addSublayer(d) }

    // Un clic agit au relâchement, dans l'élément ; au-delà de 4 points, c'est un déplacement.
    private var start: CGPoint?
    override func mouseDown(with e: NSEvent) { start = convert(e.locationInWindow, from: nil) }
    override func mouseDragged(with e: NSEvent) {
        guard let s = start else { return }
        let p = convert(e.locationInWindow, from: nil)
        if hypot(p.x - s.x, p.y - s.y) > 4 { start = nil; beginDrag(e) }
    }
    override func mouseUp(with e: NSEvent) {
        guard start != nil else { return }
        start = nil
        let p = convert(e.locationInWindow, from: nil)
        if bounds.contains(p) { action?(self, p) }
    }
    func beginDrag(_ e: NSEvent) { if let item, item.kind == .app { board?.beginDrag(item, self, e) } }
    var board: Board? { window?.contentView as? Board }
    override func menu(for event: NSEvent) -> NSMenu? { item.flatMap { board?.menu(for: $0) } }
    override func accessibilityPerformPress() -> Bool { action?(self, CGPoint(x: bounds.midX, y: bounds.midY)); return true }
}

/// Icône et nom dessous. Marges de la maquette : 5 au-dessus, 3 entre l'icône et le nom, 4 dessous.
final class Tile: Cell {
    let caption: String
    init(_ frame: CGRect, _ look: Look, _ item: Item, icon: CGFloat, caption: String? = nil, lines: Int = 1, top: CGFloat = 5, size: CGFloat = 11, isRunning: Bool) {
        self.caption = caption ?? item.name
        super.init(frame, look, item)
        let i = look.p(icon), t = look.p(top), x = ((frame.width - i) / 2).rounded()
        add(Icons.shared.image(item.path, points: i, scale: look.scale, stamp: item.changed), CGRect(x: x, y: t, width: i, height: i))
        let y = t + i + look.p(3), r = CGRect(x: 0, y: y, width: frame.width, height: lines == 1 ? look.q(14) : frame.height - y - look.p(4))
        let name = self.caption
        add(look.image(r.size) {
            let inside = CGRect(origin: .zero, size: r.size)
            if lines == 1 { look.line(name, look.font(size), look.body, in: inside, .center) } else { look.paragraph(name, look.font(size), look.body, in: inside.insetBy(dx: look.p(4), dy: 0), lines: lines) }
        }, r)
        if isRunning { dot(CGRect(x: x + i + look.p(3) - look.p(6), y: t, width: look.p(6), height: look.p(6))) }
        setAccessibilityLabel(item.note.isEmpty ? item.name : "\(item.name), \(item.note)")
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// Ligne des tiroirs : icône, nom, description, point vert si l'appli est ouverte.
final class Row: Cell {
    private var face: CALayer?, faces: (CGImage?, CGImage?)
    override func light(_ on: Bool) { CATransaction.begin(); CATransaction.setDisableActions(true); face?.contents = on ? faces.1 : faces.0; CATransaction.commit() }
    init(_ frame: CGRect, _ look: Look, _ item: Item, nameWidth: CGFloat, isRunning: Bool) {
        super.init(frame, look, item)
        let i = look.p(28), pad = look.p(10), h = frame.height
        add(Icons.shared.image(item.path, points: i, scale: look.scale, stamp: item.changed), CGRect(x: pad, y: ((h - i) / 2).rounded(), width: i, height: i))
        let x = pad + i + pad, end = frame.width - pad - look.p(6) - pad
        let r = CGRect(x: x, y: 0, width: end - x, height: h)
        func text(_ note: NSColor) -> CGImage? { look.image(r.size) {
            look.line(item.name, look.font(13, .semibold), look.strong, in: CGRect(x: 0, y: 0, width: item.note.isEmpty ? r.width : nameWidth, height: h))
            if !item.note.isEmpty { look.line(item.note, look.font(12), note, in: CGRect(x: nameWidth + pad, y: 0, width: r.width - nameWidth - pad, height: h)) }
        } }
        faces = (text(look.muted), text(look.body))
        let l = CALayer.picture(faces.0, r, look.scale); layer?.addSublayer(l); face = l
        if isRunning { dot(CGRect(x: frame.width - pad - look.p(6), y: ((h - look.p(6)) / 2).rounded(), width: look.p(6), height: look.p(6))) }
        setAccessibilityLabel(item.note.isEmpty ? item.name : "\(item.name), \(item.note)")
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// Ligne d'un thème dans les tiroirs : elle se choisit, se déplace, et reçoit une appli glissée dessus.
final class ThemeRow: Cell {
    let theme: AppTheme
    private let count: Int
    private var face: CALayer?
    var isOn: Bool? = nil { didSet { if isOn != oldValue { draw() } } }
    override var hoverTint: Bool { isOn != true }
    init(_ frame: CGRect, _ look: Look, _ theme: AppTheme, count: Int) {
        self.theme = theme; self.count = count
        super.init(frame, look, nil)
        setAccessibilityLabel("\(theme.name), \(count)")
    }
    required init?(coder: NSCoder) { fatalError() }
    private func draw() {
        let on = isOn == true, pad = look.p(10), g = look.p(16), h = bounds.height, w = bounds.width
        let img = look.image(bounds.size) {
            look.symbol(theme.symbol, on ? look.strong : look.muted, in: CGRect(x: pad, y: (h - g) / 2, width: g, height: g))
            let n = "\(count)", nw = look.width(n, look.font(11.5))
            look.line(theme.name, look.font(13, on ? .semibold : .regular), on ? look.strong : look.body, in: CGRect(x: pad * 2 + g, y: 0, width: w - pad * 4 - g - nw, height: h))
            look.line(n, look.font(11.5), on ? look.body : look.muted, in: CGRect(x: w - pad - nw, y: 0, width: nw, height: h), .right)
        }
        if let face { face.contents = img } else { let l = CALayer.picture(img, bounds, look.scale); layer?.addSublayer(l); face = l }
        setAccessibilitySelected(on)
    }
    override func menu(for event: NSEvent) -> NSMenu? { board?.menu(for: theme) }

    // Déplacement vertical pour changer l'ordre des thèmes.
    override func beginDrag(_ e: NSEvent) { board?.beginMove(self, e) }
    override func mouseDragged(with e: NSEvent) { if board?.isMoving(self) == true { board?.move(self, e) } else { super.mouseDragged(with: e) } }
    override func mouseUp(with e: NSEvent) { if board?.isMoving(self) == true { board?.endMove(self) } else { super.mouseUp(with: e) } }
}

/// Thème de l'arc : pictogramme et nom court.
final class ArcTheme: Cell {
    let theme: AppTheme
    private var face: CALayer?
    var isOn: Bool? = nil { didSet { if isOn != oldValue { draw() } } }
    override var hoverTint: Bool { false }
    init(_ frame: CGRect, _ look: Look, _ theme: AppTheme, count: Int) { self.theme = theme; super.init(frame, look, nil); setAccessibilityLabel("\(theme.name), \(count)") }
    required init?(coder: NSCoder) { fatalError() }
    private func draw() {
        let on = isOn == true, g = look.p(18), h = bounds.height, w = bounds.width, th = look.q(15), top = (h - g - look.p(3) - th) / 2
        let img = look.image(bounds.size) {
            look.symbol(theme.symbol, on ? look.strong : look.muted, in: CGRect(x: (w - g) / 2, y: top, width: g, height: g))
            look.line(theme.short, look.font(11, on ? .semibold : .regular), on ? look.strong : look.body, in: CGRect(x: 0, y: top + g + look.p(3), width: w, height: th), .center)
        }
        if let face { face.contents = img } else { let l = CALayer.picture(img, bounds, look.scale); layer?.addSublayer(l); face = l }
        setAccessibilitySelected(on)
    }
    override func menu(for event: NSEvent) -> NSMenu? { board?.menu(for: theme) }
}

/// Petit bouton à pictogramme : bascule de vues, effacer, retour.
final class Glyph: Cell {
    private var face: CALayer?
    private let symbolName: String, side: CGFloat
    override var hoverTint: Bool { false }
    var isOn = false { didSet { draw() } }
    override var hovered: Bool { didSet { draw() } }
    init(_ frame: CGRect, _ look: Look, _ symbol: String, side: CGFloat, label: String) {
        symbolName = symbol; self.side = side
        super.init(frame, look, nil)
        toolTip = label; setAccessibilityLabel(label); draw()
    }
    required init?(coder: NSCoder) { fatalError() }
    private func draw() {
        let s = look.p(side)
        let img = look.image(bounds.size) { look.symbol(symbolName, isOn || hovered ? look.strong : look.muted, in: CGRect(x: (bounds.width - s) / 2, y: (bounds.height - s) / 2, width: s, height: s)) }
        if let face { face.contents = img } else { let l = CALayer.picture(img, bounds, look.scale); layer?.addSublayer(l); face = l }
    }
    override func beginDrag(_ e: NSEvent) {}
}

/// Texte affiché tel quel (titre, pied de panneau, centre de l'arc).
final class Caption: NSView {
    private let look: Look, face = CALayer()
    init(_ frame: CGRect, _ look: Look) { self.look = look; super.init(frame: frame); wantsLayer = true; layer?.addSublayer(face) }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
    func show(_ label: String, _ draw: (CGRect) -> Void) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        face.frame = bounds; face.contentsScale = look.scale; face.contents = look.image(bounds.size) { draw(bounds) }
        CATransaction.commit()
        setAccessibilityElement(true); setAccessibilityRole(.staticText); setAccessibilityLabel(label); setAccessibilityValue(label)
    }
}
