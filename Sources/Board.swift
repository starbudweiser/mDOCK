// mDOCK — contenu du panneau : en-tête, une des quatre vues, pied. Mesures de la maquette, en points.
import AppKit
import UniformTypeIdentifiers

class FlipView: NSView {
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Champ de recherche : texte nu posé sur le fond creusé de l'en-tête.
final class SearchField: NSTextField {
    override var acceptsFirstResponder: Bool { true }
}

@MainActor
final class Board: NSView, NSTextFieldDelegate, NSDraggingSource {
    static let private_ = NSPasteboard.PasteboardType("fr.stephan.mdock.app")
    let look: Look, title: String, path: String, room: CGSize, running: Set<String>, seen: Double?, canGoBack: Bool
    static let allPath = "*"    // toutes les applis du Mac, ouvertes au raccourci
    var isAll: Bool { path == Self.allPath }
    let views: [ViewKind]       // vues proposées : sans l'arc quand le Dock n'est pas en bas
    private(set) var items: [Item], groups: [(theme: AppTheme, items: [Item])] = []
    private(set) var kind: ViewKind
    let card = FlipView()

    private var cells: [Cell] = [], themeRows: [ThemeRow] = [], arcThemes: [ArcTheme] = [], switches: [(ViewKind, Glyph)] = []
    private var field: SearchField?, clear: Glyph?, left: Caption?, right: Caption?, hub: Caption?
    private var list: NSScrollView?, ring: FlipView?, pill = CALayer(), switchPill = CALayer(), sector = CAShapeLayer()
    private(set) var query = "", dropped: (ext: String, types: [UTType])?
    private(set) var themeID = ""
    private var hot: Cell?, pick: Int?, matches: [Item]?
    private var intent: DispatchWorkItem?, lastPoint = CGPoint.zero
    private var isUsingMouse = false

    init(look: Look, title: String, path: String, items: [Item], kind: ViewKind, room: CGSize, running: Set<String>, seen: Double?, theme: String?, canGoBack: Bool, views: [ViewKind] = ViewKind.themed) {
        self.views = views; self.look = look; self.title = title; self.path = path; self.items = items; self.kind = kind; self.room = room; self.running = running; self.seen = seen; self.canGoBack = canGoBack
        super.init(frame: .zero)
        wantsLayer = true
        addSubview(card); card.wantsLayer = true
        regroup()
        themeID = groups.contains { $0.theme.id == theme } ? theme! : groups.first?.theme.id ?? ""
        registerForDraggedTypes([.fileURL, Self.private_])
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        build()
    }
    required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func regroup() {
        let c = Model.shared.config, by = Dictionary(grouping: items, by: \.theme)
        groups = Themes.ordered(c).compactMap { id in by[id].map { (Themes.make(id, c), $0) } }
    }
    func isRunning(_ i: Item) -> Bool { i.kind == .app && running.contains(i.key) }
    private func isFresh(_ i: Item) -> Bool { guard let seen else { return false }; return i.changed > seen && i.changed > Date().timeIntervalSince1970 - 7 * 86400 }

    // MARK: Construction

    var viewButtons: [ViewKind] { switches.map(\.0) }
    func show(_ k: ViewKind) { kind = k; build() }
    func reload(_ fresh: [Item]) { items = fresh; regroup(); if !groups.contains(where: { $0.theme.id == themeID }) { themeID = groups.first?.theme.id ?? "" }; build() }

    private func build() {
        intent?.cancel(); hot = nil; pick = nil
        card.subviews.forEach { $0.removeFromSuperview() }
        card.layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
        cells = []; themeRows = []; arcThemes = []; switches = []; field = nil; clear = nil; left = nil; right = nil; hub = nil; list = nil; ring = nil
        pill = CALayer(); switchPill = CALayer(); sector = CAShapeLayer()
        switch kind { case .drawers: drawers(); case .blocks: blocks(); case .arc: arc(); case .grid, .apple: grid() }
        if kind != .arc { dress(card, look.rPanel) }
        setAccessibilityElement(true); setAccessibilityRole(.group); setAccessibilityLabel(title)
        filter(first: true)
    }
    private func dress(_ v: NSView, _ radius: CGFloat) {
        v.wantsLayer = true
        guard let l = v.layer else { return }
        l.backgroundColor = look.panel.cgColor; l.cornerRadius = radius; l.cornerCurve = .continuous
        l.borderWidth = 0.5; l.borderColor = look.line.cgColor
        l.shadowColor = .black; l.shadowOpacity = 0.22; l.shadowRadius = 16; l.shadowOffset = CGSize(width: 0, height: 12)
        l.shadowPath = CGPath(roundedRect: v.bounds, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }
    private func plate(_ r: CGRect, _ color: NSColor, _ radius: CGFloat, in v: NSView) -> FlipView {
        let p = FlipView(frame: r); p.wantsLayer = true; p.layer?.backgroundColor = color.cgColor; p.layer?.cornerRadius = radius; p.layer?.cornerCurve = .continuous
        v.addSubview(p); return p
    }

    /// En-tête : titre facultatif, recherche, bascule de vues. Rend la hauteur occupée.
    private func header(in v: NSView, x: CGFloat, y: CGFloat, width: CGFloat, title shown: String?, search: Bool, placeholder: String = L.t("search.hint")) {
        let h = look.q(30), gap = look.p(14); var x = x; let end = x + width
        if canGoBack {
            let b = Glyph(CGRect(x: x - look.p(4), y: y, width: look.p(22), height: h), look, "chevron.left", side: 12, label: L.t("back"))
            b.action = { _, _ in PanelController.shared.back() }; v.addSubview(b); x += look.p(24)
        }
        if let shown {
            let f = look.font(15, .bold), w = min(look.width(shown, f) + 1, search ? width * 0.4 : end - x), c = Caption(CGRect(x: x, y: y, width: w, height: h), look)
            c.show(shown) { look.line(shown, f, look.strong, in: $0) }; v.addSubview(c); x += w + gap
        }
        guard search else { return }
        let bw = look.p(32), key = Model.shared.config.shortcut, kf = look.font(12), side = look.p(26)
        let sw = isAll ? (key == .off ? -gap : look.width(key.label, kf) + look.p(14)) : bw * CGFloat(views.count) + look.p(4)
        let kh = look.q(22), bar = isAll ? plate(CGRect(x: end - max(0, sw), y: y + (h - kh) / 2, width: max(0, sw), height: kh), look.fill, look.rTile, in: v)
                                         : plate(CGRect(x: end - sw, y: y, width: sw, height: h), look.sunken, look.rControl, in: v)
        if isAll, key != .off { let c = Caption(bar.bounds, look); c.show(key.label) { look.line(key.label, kf, look.muted, in: $0, .center) }; bar.addSubview(c) }
        switchPill.backgroundColor = look.selected.cgColor; switchPill.cornerRadius = look.rControl - look.p(2); bar.layer?.addSublayer(switchPill)
        for (i, k) in views.enumerated() {
            let g = Glyph(CGRect(x: look.p(2) + CGFloat(i) * bw, y: (h - side) / 2, width: bw, height: side), look, k.symbol, side: 15, label: L.t("view." + k.rawValue))
            g.isOn = k == kind; g.action = { _, _ in PanelController.shared.choose(k) }; bar.addSubview(g); switches.append((k, g))
            if k == kind { Motion.slide(switchPill, to: g.frame, animated: false) }
        }
        let box = plate(CGRect(x: x, y: y, width: end - sw - gap - x, height: h), look.sunken, look.rControl, in: v)
        let g = Glyph(CGRect(x: look.p(12), y: 0, width: look.p(13), height: h), look, "magnifyingglass", side: 13, label: ""); g.setAccessibilityElement(false); g.toolTip = nil; box.addSubview(g)
        let t = SearchField(), f = look.font(13), th = ceil(f.ascender - f.descender + f.leading) + 2
        t.frame = CGRect(x: look.p(31), y: ((h - th) / 2).rounded(), width: box.frame.width - look.p(31) - look.p(32), height: th)
        t.isBordered = false; t.drawsBackground = false; t.focusRingType = .none; t.font = f; t.textColor = look.strong; t.usesSingleLineMode = true; t.cell?.isScrollable = true; t.lineBreakMode = .byClipping
        t.placeholderAttributedString = NSAttributedString(string: placeholder, attributes: [.font: f, .foregroundColor: look.muted])
        t.stringValue = query; t.delegate = self; t.setAccessibilityLabel(L.t("search")); box.addSubview(t); field = t
        let c = Glyph(CGRect(x: box.frame.width - look.p(27), y: (h - look.p(18)) / 2, width: look.p(18), height: look.p(18)), look, "xmark", side: 8, label: L.t("search.clear"))
        c.layer?.backgroundColor = look.fill.cgColor; c.layer?.cornerRadius = look.p(9); c.isHidden = query.isEmpty; c.action = { [weak self] _, _ in self?.setQuery("") }; box.addSubview(c); clear = c
    }
    private func footer(y: CGFloat, width: CGFloat) {
        let pad = look.p(14), h = look.q(18), rw = (width - 2 * pad) * 0.42
        let a = Caption(CGRect(x: pad, y: y, width: width - 2 * pad - rw - look.p(16), height: h), look), b = Caption(CGRect(x: width - pad - rw, y: y, width: rw, height: h), look)
        card.addSubview(a); card.addSubview(b); left = a; right = b
    }
    /// Zone défilante, sans fond ; la barre du système n'apparaît qu'en défilant.
    private func scroller(_ r: CGRect, content: CGFloat, in v: NSView) -> FlipView {
        let s = NSScrollView(frame: r), d = FlipView(frame: CGRect(x: 0, y: 0, width: r.width, height: max(content, r.height)))
        s.drawsBackground = false; s.hasVerticalScroller = content > r.height; s.scrollerStyle = .overlay; s.autohidesScrollers = true; s.verticalScrollElasticity = content > r.height ? .allowed : .none
        s.documentView = d; d.wantsLayer = true; v.addSubview(s); list = s
        return d
    }

    // MARK: Tiroirs

    /// Toutes les applis : thèmes à gauche, grille à droite, à taille fixe (maquettes/toutes.html).
    private func everything() {
        let pad = look.p(14), W = min(look.q(930), room.width), H = min(look.q(580), room.height), nav = look.q(230)
        let top = pad + look.q(30) + look.p(8), foot = look.p(8) + look.q(18) + look.p(10), body = H - top - foot
        card.setFrameSize(CGSize(width: W, height: H))
        header(in: card, x: pad, y: pad, width: W - 2 * pad, title: nil, search: true)
        let rowH = min(look.q(30), (body / CGFloat(max(1, groups.count))).rounded(.down)), rx = look.p(6)
        let box = FlipView(frame: CGRect(x: 0, y: top, width: nav, height: body)); box.wantsLayer = true; card.addSubview(box)
        pill.backgroundColor = look.selected.cgColor; pill.cornerRadius = look.rTile; box.layer?.addSublayer(pill)
        for (i, g) in groups.enumerated() {
            let r = ThemeRow(CGRect(x: rx, y: CGFloat(i) * rowH, width: nav - 2 * rx, height: rowH), look, g.theme, count: g.items.count)
            r.action = { [weak self] _, _ in self?.setQuery("", then: g.theme.id) }; box.addSubview(r); themeRows.append(r)
        }
        ring = FlipView(frame: CGRect(x: nav, y: top, width: W - nav, height: body)); ring?.wantsLayer = true; ring?.layer?.masksToBounds = true; card.addSubview(ring!)
        _ = plate(CGRect(x: 0, y: top + body, width: W, height: 0.5), look.line, 0, in: card)
        footer(y: top + body + look.p(8), width: W)
    }
    private func fillGrid(_ shown: [Item]) {
        guard let ring else { return }
        ring.subviews.forEach { $0.removeFromSuperview() }
        cells = []; hot = nil; list = nil
        guard !shown.isEmpty else { empty(in: ring); return }
        let px = look.p(8), gap = look.p(4), r = CGRect(x: px, y: look.p(4), width: ring.bounds.width - 2 * px, height: ring.bounds.height - look.p(4))
        let n = max(1, Int((r.width + gap) / (look.q(96) + gap))), cw = ((r.width - CGFloat(n - 1) * gap) / CGFloat(n)).rounded(.down)
        let ch = look.p(8 + 52 + 3) + look.q(45) + look.p(6), some = Array(shown.prefix(120))       // au-delà, on précise sa recherche
        let d = scroller(r, content: CGFloat((some.count + n - 1) / n) * (ch + gap) - gap + look.p(10), in: ring)
        for (i, item) in some.enumerated() {
            add(Tile(CGRect(x: CGFloat(i % n) * (cw + gap), y: CGFloat(i / n) * (ch + gap), width: cw, height: ch), look, item, icon: 52, lines: 3, top: 8, size: 11.5, isRunning: isRunning(item)), to: d)
        }
    }
    private func drawers() {
        if isAll { everything(); return }
        let pad = look.p(14), W = min(look.q(724), room.width), top = pad + look.q(30) + look.p(12), nav = look.q(230), gap = look.p(12)
        let rowH = look.q(36), chrome = top + look.p(12) + look.q(18) + pad
        let H = min(max(look.q(390) + 2 * look.p(6), rowH * CGFloat(groups.count)), room.height - chrome)
        card.setFrameSize(CGSize(width: W, height: chrome + H))
        header(in: card, x: pad, y: pad, width: W - 2 * pad, title: canGoBack ? title : nil, search: true)
        let box: NSView
        if rowH * CGFloat(groups.count) > H { box = scroller(CGRect(x: pad, y: top, width: nav, height: H), content: rowH * CGFloat(groups.count), in: card); list = nil }
        else { let f = FlipView(frame: CGRect(x: pad, y: top, width: nav, height: H)); f.wantsLayer = true; card.addSubview(f); box = f }
        pill.backgroundColor = look.selected.cgColor; pill.cornerRadius = look.rTile; box.layer?.addSublayer(pill)
        for (i, g) in groups.enumerated() {
            let r = ThemeRow(CGRect(x: 0, y: CGFloat(i) * rowH, width: nav, height: rowH), look, g.theme, count: g.items.count)
            r.action = { [weak self] _, _ in self?.setQuery("", then: g.theme.id) }; box.addSubview(r); themeRows.append(r)
        }
        ring = plate(CGRect(x: pad + nav + gap, y: top, width: W - 2 * pad - nav - gap, height: H), look.block, look.rBlock, in: card)
        ring?.layer?.masksToBounds = true
        footer(y: top + H + look.p(12), width: W)
    }
    private func fillList(_ shown: [Item]) {
        if isAll { fillGrid(shown); return }
        guard let ring else { return }
        ring.subviews.forEach { $0.removeFromSuperview() }
        cells = []; hot = nil
        let pad = look.p(6), h = look.q(39), r = ring.bounds.insetBy(dx: pad, dy: pad)
        guard !shown.isEmpty else { empty(in: ring); return }
        let f = look.font(13, .semibold), names = min(max(look.q(100), shown.map { look.width($0.name, f) }.max() ?? 0), look.q(190))
        let d = scroller(r, content: CGFloat(shown.count) * h, in: ring)
        for (i, item) in shown.enumerated() { add(Row(CGRect(x: 0, y: CGFloat(i) * h, width: r.width, height: h), look, item, nameWidth: names, isRunning: isRunning(item)), to: d) }
    }
    private func empty(in v: NSView) {
        let c = Caption(CGRect(x: look.p(16), y: v.bounds.midY - look.q(24), width: v.bounds.width - look.p(32), height: look.q(48)), look), a = L.t("none.title")
        let b = dropped.map { L.t("none.file", $0.ext.uppercased()) } ?? L.t("none.text")
        c.show("\(a). \(b)") { r in
            look.line(a, look.font(13, .semibold), look.strong, in: CGRect(x: 0, y: 0, width: r.width, height: look.q(20)), .center)
            look.paragraph(b, look.font(12), look.muted, in: CGRect(x: 0, y: look.q(22), width: r.width, height: look.q(26)), lines: 2)
        }
        v.addSubview(c)
    }
    private func add(_ c: Cell, to v: NSView) {
        c.action = { [weak self] c, p in self?.run(c, p) }
        v.addSubview(c); cells.append(c)
        if let i = c.item, isFresh(i) { Motion.mark(c, look.accent, radius: look.rTile) }
    }

    /// Ouvre un tiroir, ou un secteur de l'arc.
    private func openTheme(_ id: String, animated: Bool = true) {
        guard let i = groups.firstIndex(where: { $0.theme.id == id }) else { return }
        themeID = id
        let shown = matches ?? groups[i].items
        if kind == .drawers {
            for r in themeRows { r.isOn = matches == nil && r.theme.id == id }
            pill.isHidden = matches != nil
            if let r = themeRows.first(where: { $0.theme.id == id }) { Motion.slide(pill, to: r.frame, animated: animated) }
            fillList(shown)
        } else if kind == .arc { fillArc(shown, at: i, animated: animated) }
    }

    // MARK: Quartiers

    private func blocks() {
        let pad = look.p(14), gap = look.p(8), step = look.q(1036) / 12
        // Douze colonnes, ou jusqu'à quatorze si cela évite une rangée à moitié vide ; moins sur un écran étroit.
        func lines(_ c: Int) -> Int { Themes.pack(groups.map(\.items.count), columns: c).count }
        let fits = [12, 13, 14].filter { CGFloat($0) * step + 2 * pad <= room.width }
        let columns = fits.min { (lines($0), $0) < (lines($1), $1) } ?? [10, 8, 6, 4].first { CGFloat($0) * step + 2 * pad <= room.width } ?? 4
        let W = CGFloat(columns) * step + 2 * pad, inner = W - 2 * pad, col = (inner - CGFloat(columns - 1) * gap) / CGFloat(columns)
        let top = pad + look.q(30) + look.p(12), chrome = top + look.p(12) + look.q(18) + pad
        let tileH = look.p(5 + 40 + 3) + look.q(14) + look.p(4), head = look.p(8) + look.q(18) + look.p(4)
        let rows = Themes.pack(groups.map(\.items.count), columns: columns).map { row in (row, row.map { (groups[$0.index].items.count + $0.span - 1) / $0.span }.max() ?? 1) }
        let content = rows.reduce(0) { $0 + head + CGFloat($1.1) * tileH + look.p(6) + gap } - gap
        let H = min(content, room.height - chrome)
        card.setFrameSize(CGSize(width: W, height: chrome + H))
        header(in: card, x: pad, y: pad, width: inner, title: title, search: true)
        let d = scroller(CGRect(x: pad, y: top, width: inner, height: H), content: content, in: card)
        var y: CGFloat = 0
        for (row, lines) in rows {
            var x: CGFloat = 0; let h = head + CGFloat(lines) * tileH + look.p(6)
            for (index, span) in row {
                let w = CGFloat(span) * col + CGFloat(span - 1) * gap, g = groups[index]
                let b = plate(CGRect(x: x.rounded(), y: y, width: w.rounded(), height: h), look.block, look.rBlock, in: d)
                let c = Caption(CGRect(x: look.p(12), y: look.p(8), width: b.frame.width - look.p(24), height: look.q(18)), look), n = "\(g.items.count)"
                c.show("\(g.theme.name), \(n)") { r in
                    let s = look.p(13), nw = look.width(n, look.font(12))
                    look.symbol(g.theme.symbol, look.muted, in: CGRect(x: 0, y: (r.height - s) / 2, width: s, height: s))
                    look.line(g.theme.name, look.font(12, .semibold), look.strong, in: CGRect(x: s + look.p(7), y: 0, width: r.width - s - look.p(9) - nw, height: r.height))
                    look.line(n, look.font(12), look.muted, in: CGRect(x: r.width - nw, y: 0, width: nw, height: r.height), .right)
                }
                b.addSubview(c)
                let tw = (b.frame.width - look.p(16)) / CGFloat(span)
                for (i, item) in g.items.enumerated() {
                    add(Tile(CGRect(x: look.p(8) + (CGFloat(i % span) * tw).rounded(), y: head + CGFloat(i / span) * tileH, width: tw.rounded(), height: tileH), look, item, icon: 40, isRunning: isRunning(item)), to: b)
                }
                x += w + gap
            }
            y += h + gap
        }
        footer(y: top + H + look.p(12), width: W)
    }

    // MARK: Arc

    private static let arcSize = CGSize(width: 700, height: 352)
    private var arcCenter: CGPoint { CGPoint(x: look.q(350), y: look.q(352)) }
    private func arc() {
        let w = look.q(Self.arcSize.width), h = look.q(Self.arcSize.height), bar = look.q(30) + look.p(12), gap = look.p(10), bw = look.q(440)
        card.setFrameSize(CGSize(width: w, height: bar + gap + h))
        card.layer?.backgroundColor = nil; card.layer?.borderWidth = 0; card.layer?.shadowOpacity = 0
        let tools = FlipView(frame: CGRect(x: ((w - bw) / 2).rounded(), y: 0, width: bw, height: bar)); card.addSubview(tools); dress(tools, look.rPanel)
        header(in: tools, x: look.p(6), y: look.p(6), width: bw - look.p(12), title: nil, search: true, placeholder: L.t("search.short"))
        let z = FlipView(frame: CGRect(x: 0, y: bar + gap, width: w, height: h)); z.wantsLayer = true; card.addSubview(z)
        let c = arcCenter
        func half(_ r0: CGFloat, _ r1: CGFloat) -> CGPath {
            let p = CGMutablePath(); p.addArc(center: c, radius: look.q(r1), startAngle: .pi, endAngle: 2 * .pi, clockwise: false)
            if r0 > 0 { p.addArc(center: c, radius: look.q(r0), startAngle: 2 * .pi, endAngle: .pi, clockwise: true) }
            p.closeSubpath(); return p
        }
        let base = CAShapeLayer(); base.path = half(0, 350); base.fillColor = look.panel.cgColor; base.strokeColor = look.line.cgColor; base.lineWidth = 0.5
        base.shadowColor = .black; base.shadowOpacity = 0.22; base.shadowRadius = 16; base.shadowOffset = CGSize(width: 0, height: 12); base.shadowPath = base.path
        let band = CAShapeLayer(); band.path = half(126, 210); band.fillColor = look.block.cgColor
        let step = CGFloat.pi / CGFloat(max(1, groups.count)), s = CGMutablePath()
        s.addArc(center: .zero, radius: look.q(210), startAngle: .pi, endAngle: .pi + step, clockwise: false); s.addArc(center: .zero, radius: look.q(126), startAngle: .pi + step, endAngle: .pi, clockwise: true); s.closeSubpath()
        sector.path = s; sector.fillColor = look.selected.cgColor; sector.position = c
        for l in [base, band, sector] { z.layer?.addSublayer(l) }
        for (i, g) in groups.enumerated() {
            let a = CGFloat.pi - (CGFloat(i) + 0.5) * step, tw = look.q(52), th = look.q(46)
            let t = ArcTheme(CGRect(x: (c.x + look.q(168) * cos(a) - tw / 2).rounded(), y: (c.y - look.q(168) * sin(a) - th / 2).rounded(), width: tw, height: th), look, g.theme, count: g.items.count)
            t.action = { [weak self] _, _ in self?.setQuery("", then: g.theme.id) }; z.addSubview(t); arcThemes.append(t)
        }
        let r = FlipView(frame: z.bounds); r.wantsLayer = true; z.addSubview(r, positioned: .below, relativeTo: arcThemes.first); ring = r
        let u = Caption(CGRect(x: look.q(250), y: h - look.q(98), width: look.q(200), height: look.q(86)), look); z.addSubview(u); hub = u
    }
    private func fillArc(_ shown: [Item], at index: Int, animated: Bool) {
        guard let ring else { return }
        let step = 180 / CGFloat(max(1, groups.count)), gapA: CGFloat = 16.6, c = arcCenter, all = matches != nil
        CATransaction.begin(); CATransaction.setAnimationDuration(Motion.isOn && animated ? 0.34 : 0); CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(controlPoints: 0.3, 1.07, 0.3, 1))
        sector.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(index) * step * .pi / 180)); sector.opacity = all ? 0 : 1
        CATransaction.commit()
        for t in arcThemes { t.isOn = !all && t.theme.id == groups[index].theme.id }
        ring.subviews.forEach { $0.removeFromSuperview() }; cells = []; hot = nil
        // Dix places : au-delà, les neuf plus ouvertes, puis « +N » qui mène au tiroir.
        let more = shown.count > 10 ? shown.count - 9 : 0
        let some = more > 0 ? (all ? Array(shown.prefix(9)) : Array(shown.sorted { launches($0) > launches($1) }.prefix(9))) : shown
        let n = some.count + (more > 0 ? 1 : 0), span = CGFloat(max(0, n - 1)) * gapA
        let mid = all ? 90 : max(8 + span / 2, min(172 - span / 2, (CGFloat(index) + 0.5) * step))
        let w = look.q(74), h = look.p(5 + 42 + 3) + look.q(14) + look.p(4)
        func place(_ k: Int) -> CGRect { let a = (180 - (mid - span / 2 + CGFloat(k) * gapA)) * .pi / 180; return CGRect(x: (c.x + look.q(284) * cos(a) - w / 2).rounded(), y: (c.y - look.q(284) * sin(a) - look.q(32)).rounded(), width: w, height: h) }
        for (k, item) in some.enumerated() { add(Tile(place(k), look, item, icon: 42, isRunning: isRunning(item)), to: ring) }
        if more > 0 {
            let r = place(n - 1), g = Glyph(CGRect(x: r.midX - look.p(21), y: r.minY + look.p(5), width: look.p(42), height: look.p(42)), look, "ellipsis", side: 16, label: L.t("more", more))
            g.layer?.backgroundColor = look.fill.cgColor; g.action = { _, _ in PanelController.shared.choose(.drawers, keep: false) }; ring.addSubview(g)
        }
        if animated { Motion.cascade(ring.subviews, step: 0.02) }
        say(nil)
    }
    private func launches(_ i: Item) -> Int { Model.shared.usage.launches[i.key] ?? 0 }

    // MARK: Grille

    /// « Adobe After Effects » dans le dossier Adobe : le préfixe répété saute.
    static func short(_ name: String, in folder: String) -> String { name.hasPrefix(folder + " ") ? String(name.dropFirst(folder.count + 1)) : name }

    private func grid() {
        let n = items.count, pad = look.p(14), cw = look.q(104)
        let c = min(n <= 4 ? max(n, 3) : n <= 10 ? 5 : n <= 18 ? 6 : 7, max(3, Int((room.width - 2 * pad) / cw))), W = CGFloat(c) * cw + 2 * pad
        let names = items.map { Self.short($0.name, in: title) }, f = look.font(11.5), lh = ceil(f.ascender - f.descender + f.leading)
        let lines = max(2, min(3, names.map { Int(ceil(($0 as NSString).boundingRect(with: NSSize(width: cw - look.p(8), height: 400), options: .usesLineFragmentOrigin, attributes: [.font: f]).height / lh)) }.max() ?? 2))
        let cellH = look.p(8 + 52 + 3) + ceil(CGFloat(lines) * lh) + look.p(4), top = pad + look.q(30) + look.p(6), g = look.p(2)
        let content = CGFloat((n + c - 1) / c) * (cellH + g) - g, H = max(n == 0 ? look.q(70) : 0, min(content, room.height - top - pad))
        card.setFrameSize(CGSize(width: W, height: top + H + pad))
        header(in: card, x: pad, y: pad, width: W - 2 * pad, title: title, search: false)
        let d = scroller(CGRect(x: pad, y: top, width: W - 2 * pad, height: H), content: content, in: card)
        if n == 0 { empty(in: d) }
        for (i, item) in items.enumerated() {
            add(Tile(CGRect(x: CGFloat(i % c) * cw, y: CGFloat(i / c) * (cellH + g), width: cw, height: cellH), look, item, icon: 52, caption: names[i], lines: lines, top: 8, size: 11.5, isRunning: isRunning(item)), to: d)
        }
    }

    /// Noms qui ne tiennent pas dans leur place (essais).
    func cutNames() -> [String] {
        cells.compactMap { c in
            if let t = c as? Tile { return kind == .grid ? nil : look.width(t.caption, look.font(11)) > t.frame.width ? t.caption : nil }
            guard let i = c.item, c is Row, !i.note.isEmpty else { return nil }
            let names = min(max(look.q(100), cells.compactMap(\.item?.name).map { look.width($0, look.font(13, .semibold)) }.max() ?? 0), look.q(190)), rest = c.frame.width - look.p(74) - look.p(10) - names
            return look.width(i.note, look.font(12)) > rest ? i.note : nil
        } + themeRows.compactMap { r in look.width(r.theme.name, look.font(13, .semibold)) + look.width("88", look.font(11.5)) + look.p(56) > r.frame.width ? r.theme.name : nil }
          + arcThemes.compactMap { t in look.width(t.theme.short, look.font(11, .semibold)) > t.frame.width ? t.theme.short : nil }
    }

    /// Ordre d'entrée des éléments (entree-cascade).
    var entrance: [NSView] {
        switch kind {
        case .blocks: var seen: [NSView] = []; for c in cells { if let b = c.superview, seen.last !== b { seen.append(b) } }; return seen
        case .drawers: return isAll ? [] : Array(cells)
        case .arc: return ring?.subviews ?? []
        case .grid, .apple: return cells
        }
    }

    // Lecture pour les essais
    var shownNames: [String] { cells.filter { $0.alphaValue > 0.5 }.compactMap { $0.item?.name } }
    var pickedName: String? { cells.first { $0.picked }?.item?.name }
    var themeOrder: [String] { groups.map(\.theme.id) }
    func center(of name: String) -> CGPoint? {
        let v: NSView? = cells.first { $0.item?.name == name } ?? themeRows.first { $0.theme.id == name } ?? arcThemes.first { $0.theme.id == name } ?? switches.first { $0.0.rawValue == name }?.1
        return v.map { $0.convert(CGPoint(x: $0.bounds.midX, y: $0.bounds.midY), to: nil) }
    }

    // MARK: Recherche

    func controlTextDidChange(_ n: Notification) { query = field?.stringValue ?? ""; filter() }
    func setQuery(_ q: String, then theme: String? = nil) {
        query = q; dropped = nil; field?.stringValue = q
        if let theme { themeID = theme }
        filter(); focusField()
    }
    func focusField() { if let field { window?.makeFirstResponder(field); field.currentEditor()?.selectedRange = NSRange(location: (field.stringValue as NSString).length, length: 0) } else { window?.makeFirstResponder(self) } }

    static func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: nil) }
    /// Applis qui répondent à la recherche (nom, description, thème), le nom d'abord, puis les plus lancées.
    static func search(_ items: [Item], _ query: String, theme: (Item) -> String, launches: (Item) -> Int) -> [Item] {
        let q = plain(query), words = q.split(separator: " ").map(String.init)
        let hits = items.filter { i in let text = plain("\(i.name) \(i.note) \(theme(i))"); return words.allSatisfy(text.contains) }
        func rank(_ i: Item) -> Int { let n = plain(i.name); return n.hasPrefix(q) ? 0 : n.contains(q) ? 1 : 2 }
        return hits.enumerated().sorted { a, b in
            let x = (rank(a.element), -launches(a.element), a.offset), y = (rank(b.element), -launches(b.element), b.offset); return x < y
        }.map(\.element)
    }
    private func filter(first: Bool = false) {
        let active = !query.trimmingCharacters(in: .whitespaces).isEmpty || dropped != nil
        if active {
            var hits = Self.search(items, query, theme: { i in groups.first { $0.theme.id == i.theme }?.theme.name ?? "" }, launches: launches)
            if let d = dropped { hits = hits.filter { $0.kind == .app && $0.opens(d.types, d.ext) } }
            matches = hits
        } else { matches = nil }
        clear?.isHidden = query.isEmpty
        let keys = Set((matches ?? []).map(\.path))
        if kind == .drawers || kind == .arc {
            openTheme(themeID, animated: !first && matches == nil)
            let with = Set((matches ?? []).map(\.theme))
            Motion.dim(themeRows + arcThemes) { v in active && !isAll && !with.contains((v as? ThemeRow)?.theme.id ?? (v as? ArcTheme)?.theme.id ?? "") }
        } else { Motion.dim(cells) { v in active && !keys.contains((v as? Cell)?.item?.path ?? "") } }
        choose(active ? cells.firstIndex { $0.item?.path == matches?.first?.path } : nil)
        say(nil)
    }

    // MARK: Pied et centre de l'arc

    private func say(_ i: Item?) {
        let theme = groups.first { $0.theme.id == (i?.theme ?? themeID) }?.theme.name ?? ""
        let n = matches?.count ?? 0, found = n == 0 ? L.t("found.none") : n == 1 ? L.t("found.one") : L.t("found.many", n)
        if let hub {
            let a = i?.name ?? (matches != nil ? found : theme), count = groups.first { $0.theme.id == themeID }?.items.count ?? 0
            let b = i.map { $0.note.isEmpty ? theme : $0.note } ?? (matches != nil ? (n == 0 ? L.t("none.short") : L.t("enter.first")) : L.t(count == 1 ? "apps.one" : "apps", count))
            hub.show("\(a), \(b)") { r in
                let h = look.q(30); look.paragraph(b, look.font(12), look.muted, in: CGRect(x: look.q(12), y: r.height - h, width: r.width - look.q(24), height: h), lines: 2)
                look.line(a, look.font(14, .semibold), look.strong, in: CGRect(x: 0, y: r.height - h - look.q(20), width: r.width, height: look.q(18)), .center)
            }
        }
        guard let left, let right else { return }
        let bold = look.font(12, .semibold), plain = look.font(12), s = NSMutableAttributedString(); var r = ""
        func put(_ t: String, _ f: NSFont, _ c: NSColor) { s.append(NSAttributedString(string: t, attributes: [.font: f, .foregroundColor: c])) }
        if isAll {
            if let i = i ?? (matches != nil ? cells.first { $0.picked }?.item : nil) {
                put(i.name, bold, look.strong); put("  " + (i.note.isEmpty ? groups.first { $0.theme.id == i.theme }?.theme.name ?? "" : i.note), plain, look.muted)
            } else { put(matches != nil ? found : L.t("total", items.count, groups.count), plain, look.muted) }
            r = L.t("all.keys")
            left.show(s.string) { look.line(s, in: $0) }; right.show(r) { look.line(r, plain, look.muted, in: $0, .right) }
            return
        }
        if let i {
            put(i.name, bold, look.strong); if !i.note.isEmpty { put("  " + i.note, plain, look.muted) }
            r = [i.kind == .app ? theme : L.t("kind.folder"), isRunning(i) ? L.t("open") : nil, isFresh(i) ? L.t("fresh") : nil].compactMap { $0 }.joined(separator: " · ")
        } else if let matches {
            put(found, bold, look.strong); put(" " + (dropped.map { L.t("found.file", $0.ext.uppercased()) } ?? L.t("found.for", query.trimmingCharacters(in: .whitespaces))), plain, look.muted)
            r = matches.first.map { L.t(dropped == nil ? "enter" : "drop", $0.name) } ?? L.t("esc")
        } else {
            let on = items.filter(isRunning).count
            put(L.t("total", items.count, groups.count), plain, look.muted); r = on == 1 ? L.t("running.one") : L.t("running", on)
        }
        left.show(s.string) { look.line(s, in: $0) }; right.show(r) { look.line(r, plain, look.muted, in: $0, .right) }
    }

    // MARK: Souris

    private func cell(at p: CGPoint) -> Cell? { var v = hitTest(p.applying(.identity)); while let x = v, !(x is Cell) { v = x.superview }; return v as? Cell }
    override func hitTest(_ p: NSPoint) -> NSView? { let v = super.hitTest(p); return v === self || v === card && kind == .arc ? nil : v }
    override func mouseMoved(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil), d = CGPoint(x: p.x - lastPoint.x, y: p.y - lastPoint.y); lastPoint = p
        guard abs(d.x) + abs(d.y) > 0.5 else { return }
        isUsingMouse = true
        let c = cell(at: superview?.convert(e.locationInWindow, from: nil) ?? e.locationInWindow)
        if c !== hot { hot?.hovered = false; c?.hovered = true; hot = c; say(c?.item) }
        // intention-devinee : un thème s'ouvre quand le pointeur s'y pose. En route vers la liste, il a plus de temps pour traverser les autres.
        guard matches == nil else { return }
        var aim = (c as? ThemeRow)?.theme.id ?? (c as? ArcTheme)?.theme.id
        if kind == .arc, aim == nil, let ring { aim = arcTheme(at: ring.convert(e.locationInWindow, from: nil)) }
        intent?.cancel()
        guard let aim, aim != themeID else { return }
        let toList = kind == .drawers && d.x > 0 && d.x > abs(d.y) * 0.8
        let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.openTheme(aim); if self?.kind == .drawers { self?.say(nil) } } }
        intent = w; DispatchQueue.main.asyncAfter(deadline: .now() + (toList ? 0.25 : 0.07), execute: w)
    }
    private func arcTheme(at p: CGPoint) -> String? {
        let x = p.x - arcCenter.x, y = arcCenter.y - p.y, r = hypot(x, y)
        guard y >= 0, r > look.q(126), r < look.q(210), !groups.isEmpty else { return nil }
        return groups[min(groups.count - 1, Int((.pi - atan2(y, x)) / (.pi / CGFloat(groups.count))))].theme.id
    }
    override func mouseExited(with e: NSEvent) { intent?.cancel(); hot?.hovered = false; hot = nil; say(nil) }

    private func run(_ c: Cell, _ p: CGPoint) {
        guard let i = c.item else { return }
        if NSEvent.modifierFlags.contains(.command) { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: i.path)]); PanelController.shared.close(); return }
        if i.kind == .folder { PanelController.shared.enter(i); return }
        Motion.ink(c, at: p, look.selected)
        PanelController.shared.launch(i)
    }

    // MARK: Clavier

    private func choose(_ i: Int?) {
        if let pick, cells.indices.contains(pick) { cells[pick].picked = false }
        for c in cells where c.picked { c.picked = false }
        pick = i
        guard let i, cells.indices.contains(i) else { return }
        cells[i].picked = true; cells[i].scrollToVisible(cells[i].bounds)
        if !isUsingMouse || matches == nil { say(cells[i].item) }
    }
    /// Appli la plus proche dans la direction de la flèche, parmi celles qui restent éclairées.
    private func step(_ dx: CGFloat, _ dy: CGFloat) {
        let ok = cells.indices.filter { cells[$0].alphaValue > 0.5 }
        guard let now = pick, cells.indices.contains(now) else { choose(ok.first); return }
        func mid(_ i: Int) -> CGPoint { cells[i].convert(CGPoint(x: cells[i].bounds.midX, y: cells[i].bounds.midY), to: card) }
        let o = mid(now)
        let best = ok.filter { $0 != now }.compactMap { i -> (Int, CGFloat)? in
            let m = mid(i), a = (m.x - o.x) * dx + (m.y - o.y) * dy, b = abs((m.x - o.x) * dy) + abs((m.y - o.y) * dx)
            return a > 4 ? (i, a + 2.5 * b) : nil
        }.min { $0.1 < $1.1 }
        if let best { isUsingMouse = false; choose(best.0) }
    }
    private func turn(_ d: Int) {
        guard matches == nil, let i = groups.firstIndex(where: { $0.theme.id == themeID }), !groups.isEmpty else { return }
        openTheme(groups[(i + d + groups.count) % groups.count].theme.id); choose(cells.isEmpty ? nil : 0)
    }
    /// Touche de commande. Vrai si elle a servi.
    private func command(_ s: Selector) -> Bool {
        let bare = query.isEmpty
        switch s {
        case #selector(moveUp(_:)): step(0, -1)
        case #selector(moveDown(_:)): step(0, 1)
        case #selector(moveLeft(_:)) where bare: !isAll && (kind == .drawers || kind == .arc) ? turn(-1) : step(-1, 0)
        case #selector(moveRight(_:)) where bare: !isAll && (kind == .drawers || kind == .arc) ? turn(1) : step(1, 0)
        case #selector(insertTab(_:)) where kind != .grid: isAll ? turn(1) : PanelController.shared.cycle(1)
        case #selector(insertBacktab(_:)) where kind != .grid: isAll ? turn(-1) : PanelController.shared.cycle(-1)
        case #selector(insertNewline(_:)): if let pick, cells.indices.contains(pick) { run(cells[pick], CGPoint(x: cells[pick].bounds.midX, y: cells[pick].bounds.midY)) } else { NSSound.beep() }
        case #selector(cancelOperation(_:)): if !query.isEmpty && !isAll { setQuery("") } else if canGoBack { PanelController.shared.back() } else { PanelController.shared.close() }
        default: return false
        }
        return true
    }
    func control(_ c: NSControl, textView: NSTextView, doCommandBy s: Selector) -> Bool { command(s) }
    override func doCommand(by s: Selector) { if !command(s) { super.doCommand(by: s) } }
    /// Dans une grille, taper les premières lettres désigne l'appli.
    private var typed = "", typedAt = Date.distantPast
    override func insertText(_ s: Any) {
        guard let t = s as? String else { return }
        typed = Date().timeIntervalSince(typedAt) > 1 ? t : typed + t; typedAt = Date()
        let q = Self.plain(typed)
        if let i = cells.firstIndex(where: { ($0 as? Tile).map { Self.plain($0.caption).hasPrefix(q) } == true }) ?? cells.firstIndex(where: { $0.item.map { Self.plain($0.name).contains(q) } == true }) { choose(i) }
    }
    override func keyDown(with e: NSEvent) { interpretKeyEvents([e]) }

    // MARK: Glisser

    private var movingApp: Item?
    func beginDrag(_ i: Item, _ c: Cell, _ e: NSEvent) {
        let p = NSPasteboardItem(); p.setString(i.key, forType: Self.private_)
        let d = NSDraggingItem(pasteboardWriter: p), s = look.p(40), at = convert(e.locationInWindow, from: nil)
        d.setDraggingFrame(CGRect(x: at.x - s / 2, y: at.y - s / 2, width: s, height: s), contents: Icons.shared.image(i.path, points: s, scale: look.scale, stamp: i.changed).map { NSImage(cgImage: $0, size: NSSize(width: s, height: s)) })
        movingApp = i; hot?.hovered = false; hot = nil
        beginDraggingSession(with: [d], event: e, source: self)
    }
    func draggingSession(_ s: NSDraggingSession, sourceOperationMaskFor c: NSDraggingContext) -> NSDragOperation { c == .withinApplication ? .move : [] }
    func draggingSession(_ s: NSDraggingSession, endedAt p: NSPoint, operation: NSDragOperation) { movingApp = nil; for r in themeRows { r.picked = false } }

    private func target(_ s: NSDraggingInfo) -> Cell? { cell(at: superview?.convert(s.draggingLocation, from: nil) ?? s.draggingLocation) }
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation {
        if movingApp == nil, let u = (s.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL])?.first {
            let t = (try? u.resourceValues(forKeys: [.contentTypeKey]))?.contentType ?? UTType(filenameExtension: u.pathExtension)
            dropped = (u.pathExtension.isEmpty ? L.t("kind.file") : u.pathExtension, t.map { [$0] } ?? []); filter()
        }
        return draggingUpdated(s)
    }
    override func draggingUpdated(_ s: NSDraggingInfo) -> NSDragOperation {
        let c = target(s)
        if let movingApp {
            let row = c as? ThemeRow
            for r in themeRows { r.picked = r === row && r.theme.id != movingApp.theme }
            return row != nil && row!.theme.id != movingApp.theme ? .move : []
        }
        guard let i = c?.item, matches?.contains(where: { $0.path == i.path }) == true else { return [] }
        if let k = cells.firstIndex(where: { $0 === c }), k != pick { choose(k); say(i) }
        return .copy
    }
    override func draggingExited(_ s: NSDraggingInfo?) { if movingApp == nil { dropped = nil; filter() } else { for r in themeRows { r.picked = false } } }
    override func performDragOperation(_ s: NSDraggingInfo) -> Bool {
        if let movingApp { guard let r = target(s) as? ThemeRow else { return false }; PanelController.shared.file(movingApp, under: r.theme.id); return true }
        guard let i = target(s)?.item, let urls = s.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty else { return false }
        PanelController.shared.launch(i, with: urls)
        return true
    }

    // Ordre des thèmes (reordonnement-souple)
    private var moving: (row: ThemeRow, grab: CGFloat, to: Int)?
    func isMoving(_ r: ThemeRow) -> Bool { moving?.row === r }
    func beginMove(_ r: ThemeRow, _ e: NSEvent) {
        guard matches == nil, let i = themeRows.firstIndex(of: r), let v = r.superview else { return }
        moving = (r, v.convert(e.locationInWindow, from: nil).y - r.frame.minY, i); v.addSubview(r); r.hovered = false
        if r.theme.id == themeID { pill.isHidden = true }; r.picked = true
    }
    func move(_ r: ThemeRow, _ e: NSEvent) {
        guard let m = moving, let v = r.superview, let from = themeRows.firstIndex(of: r) else { return }
        let h = r.frame.height, y = min(max(v.convert(e.locationInWindow, from: nil).y - m.grab, 0), h * CGFloat(themeRows.count - 1)), to = Int((y / h).rounded())
        r.setFrameOrigin(NSPoint(x: 0, y: y))
        guard to != m.to else { return }
        moving?.to = to
        for (i, o) in themeRows.enumerated() where o !== r { Motion.shift(o, y: h * CGFloat(i + (i > from && i <= to ? -1 : i < from && i >= to ? 1 : 0))) }
    }
    func endMove(_ r: ThemeRow) {
        guard let m = moving, let from = themeRows.firstIndex(of: r) else { return }
        moving = nil; r.picked = false
        if m.to != from {
            var ids = groups.map(\.theme.id); ids.insert(ids.remove(at: from), at: m.to)
            var rest = ids; Model.shared.config.themeOrder = Themes.ordered(Model.shared.config).map { ids.contains($0) ? rest.removeFirst() : $0 }
        }
        PanelController.shared.refresh()
    }

    // MARK: Menus

    func menu(for i: Item) -> NSMenu {
        let m = NSMenu(); m.autoenablesItems = false; let c = Model.shared.config, p = PanelController.shared
        m.add(L.t("item.open")) { p.launch(i) }
        m.add(L.t("item.reveal")) { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: i.path)]); p.close() }
        guard i.kind == .app else { return m }
        m.addItem(.separator())
        let sub = NSMenu(); sub.autoenablesItems = false
        for id in Themes.ordered(c) { sub.add(Themes.make(id, c).name, on: id == i.theme) { p.file(i, under: id) } }
        sub.addItem(.separator())
        sub.add(L.t("theme.new")) { p.ask(L.t("theme.newTitle"), "") { n in let id = "u-" + UUID().uuidString.prefix(8).lowercased(); Model.shared.config.themeNames[id] = n; Model.shared.config.themeOf[i.key] = id } }
        let s = NSMenuItem(title: L.t("item.file"), action: nil, keyEquivalent: ""); s.submenu = sub; m.addItem(s)
        m.add(L.t("item.note")) { p.ask(L.t("item.noteTitle", i.name), i.note) { n in Model.shared.config.notes[i.key] = n } }
        if c.themeOf[i.key] != nil || c.notes[i.key] != nil { m.add(L.t("item.reset")) { Model.shared.config.themeOf[i.key] = nil; Model.shared.config.notes[i.key] = nil; p.refresh() } }
        if isRunning(i) { m.addItem(.separator()); m.add(L.t("item.quit", i.name)) { NSRunningApplication.runningApplications(withBundleIdentifier: i.key).forEach { $0.terminate() }; p.close() } }
        return m
    }
    func menu(for t: AppTheme) -> NSMenu {
        let m = NSMenu(); m.autoenablesItems = false; let p = PanelController.shared
        m.add(L.t("theme.rename")) { p.ask(L.t("theme.renameTitle"), t.name) { n in Model.shared.config.themeNames[t.id] = n } }
        if Model.shared.config.themeNames[t.id] != nil {
            m.add(L.t(Themes.ids.contains(t.id) ? "theme.reset" : "theme.delete")) {
                Model.shared.config.themeNames[t.id] = nil
                if !Themes.ids.contains(t.id) { Model.shared.config.themeOf = Model.shared.config.themeOf.filter { $0.value != t.id } }
                p.refresh()
            }
        }
        return m
    }
}

final class MenuAction: NSObject {
    private let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
    @objc func go() { run() }
}
extension NSMenu {
    func add(_ title: String, key: String = "", on: Bool = false, _ action: @escaping () -> Void) {
        let t = MenuAction(action), i = NSMenuItem(title: title, action: #selector(MenuAction.go), keyEquivalent: key)
        i.target = t; i.representedObject = t; i.state = on ? .on : .off; addItem(i)
    }
}
