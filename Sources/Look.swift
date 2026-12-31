// mDOCK — apparence du panneau : couleurs, mesures et textes de la maquette (maquettes/maquettes.css, « Flat Mat »).
import AppKit

struct Look {
    let dark: Bool, zoom: CGFloat, text: CGFloat, scale: CGFloat
    // Arrondis de la maquette : panneau, bloc, tuile et ligne, champ et bascule.
    var rPanel: CGFloat { p(10) }; var rBlock: CGFloat { p(7) }; var rTile: CGFloat { p(6) }; var rControl: CGFloat { p(7) }

    /// Mesure à la taille de l'interface ; `q` suit aussi la taille du texte.
    func p(_ v: CGFloat) -> CGFloat { (v * zoom).rounded() }
    func q(_ v: CGFloat) -> CGFloat { (v * zoom * text).rounded() }

    private static func hex(_ v: UInt32, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a) }
    private func c(_ d: NSColor, _ l: UInt32) -> NSColor { dark ? d : Self.hex(l) }
    var strong: NSColor { c(Self.hex(0xf3ead8), 0x1c180e) }
    var body: NSColor { c(Self.hex(0xe4dccb), 0x2b2619) }
    var muted: NSColor { c(Self.hex(0xaaa498), 0x5c533d) }        // un cran plus clair que Socle : 4,8:1 sur un bloc, 5,4:1 sur le panneau
    var line: NSColor { c(Self.hex(0xffffff, 0.09), 0xd6c9ab) }
    var fill: NSColor { c(Self.hex(0xffffff, 0.08), 0xe1d6bd) }
    var selected: NSColor { c(Self.hex(0xffffff, 0.15), 0xdbcdae) }
    var panel: NSColor { c(Self.hex(0x2c2c31), 0xf7f1e3) }
    var block: NSColor { c(Self.hex(0xffffff, 0.045), 0xefe7d3) }
    var sunken: NSColor { c(Self.hex(0x1c1c1f), 0xe6dcc4) }
    var accent: NSColor { c(Self.hex(0x409cff), 0x035a87) }
    var running: NSColor { c(Self.hex(0x30d158), 0x276038) }

    func font(_ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont { Fonts.ns(size * zoom * text, weight) }

    /// Image dessinée une fois, à la densité de l'écran : elle ne coûte plus rien ensuite.
    func image(_ size: CGSize, _ draw: () -> Void) -> CGImage? {
        let w = Int((size.width * scale).rounded(.up)), h = Int((size.height * scale).rounded(.up))
        guard w > 0, h > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: scale, y: -scale)
        NSGraphicsContext.saveGraphicsState(); defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        draw()
        return ctx.makeImage()
    }
    enum Align { case left, center, right }
    /// Une ligne, coupée par « … » si elle dépasse, centrée en hauteur dans `r`.
    func line(_ s: String, _ font: NSFont, _ color: NSColor, in r: CGRect, _ align: Align = .left) { line(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color]), in: r, align) }
    func line(_ s: NSAttributedString, in r: CGRect, _ align: Align = .left) {
        let m = NSMutableAttributedString(attributedString: s), para = NSMutableParagraphStyle()
        para.lineBreakMode = .byTruncatingTail; para.alignment = align == .left ? .left : align == .center ? .center : .right
        m.addAttribute(.paragraphStyle, value: para, range: NSRange(location: 0, length: m.length))
        let h = ceil(m.size().height)
        m.draw(with: CGRect(x: r.minX, y: r.minY + ((r.height - h) / 2).rounded(), width: r.width, height: h), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }
    func paragraph(_ s: String, _ font: NSFont, _ color: NSColor, in r: CGRect, lines: Int) {
        let para = NSMutableParagraphStyle(); para.alignment = .center; para.lineBreakMode = .byWordWrapping
        let height = min(r.height, ceil(font.ascender - font.descender + font.leading) * CGFloat(lines) + 1)
        NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: para]).draw(with: CGRect(x: r.minX, y: r.minY, width: r.width, height: height), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
    }
    func symbol(_ name: String, _ color: NSColor, in r: CGRect, weight: NSFont.Weight = .regular) {
        guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil), let img = base.withSymbolConfiguration(.init(pointSize: r.height, weight: weight).applying(.init(paletteColors: [color]))) else { return }
        let k = min(r.width / img.size.width, r.height / img.size.height), s = CGSize(width: img.size.width * k, height: img.size.height * k)
        img.draw(in: CGRect(x: r.midX - s.width / 2, y: r.midY - s.height / 2, width: s.width, height: s.height), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
    }
    func width(_ s: String, _ font: NSFont) -> CGFloat { ceil((s as NSString).size(withAttributes: [.font: font]).width) }
}

extension CALayer {
    /// Calque d'image, sans animation implicite.
    static func picture(_ image: CGImage?, _ frame: CGRect, _ scale: CGFloat) -> CALayer {
        let l = CALayer(); l.contents = image; l.contentsScale = scale; l.frame = frame; l.contentsGravity = .resize
        l.actions = ["contents": NSNull(), "position": NSNull(), "bounds": NSNull(), "opacity": NSNull()]
        return l
    }
}
