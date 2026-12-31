// mDOCK — effets repris de sHADEX, avec leurs réglages : bouton-en-panneau, entree-cascade, pastille-glissante, encre-selection,
// focus-contextuel, reordonnement-souple, repere-nouveaute. Position, échelle et opacité seulement, joués une fois par Core Animation :
// le système les compose, mDOCK ne calcule rien pendant le mouvement et rien ne tourne au repos.
import AppKit

@MainActor
enum Motion {
    static var isOn: Bool { Model.shared.config.effects && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    private static func basic(_ key: String, _ from: Any, _ to: Any, _ duration: Double, _ curve: CAMediaTimingFunction) -> CABasicAnimation {
        let a = CABasicAnimation(keyPath: key); a.fromValue = from; a.toValue = to; a.duration = duration; a.timingFunction = curve; return a
    }
    private static func carry(_ from: CGRect, _ to: CGRect) -> CATransform3D {
        CATransform3DConcat(CATransform3DMakeScale(max(0.01, from.width / to.width), max(0.01, from.height / to.height), 1), CATransform3DMakeTranslation(from.minX - to.minX, from.minY - to.minY, 0))
    }

    /// bouton-en-panneau : l'icône du Dock grandit et devient le panneau (420 ms), puis s'y replie (336 ms).
    static func grow(_ card: NSView, from r: CGRect) {
        guard isOn, let l = card.layer else { return }
        let g = CAAnimationGroup(); g.duration = 0.42
        let fade = CAKeyframeAnimation(keyPath: "opacity"); fade.values = [0, 1, 1]; fade.keyTimes = [0, 0.35, 1]; fade.duration = 0.42
        g.animations = [basic("transform", carry(r, card.frame), CATransform3DIdentity, 0.42, CAMediaTimingFunction(controlPoints: 0.3, 1.07, 0.3, 1)), fade]
        l.add(g, forKey: "panneau")
    }
    static func shrink(_ card: NSView, to r: CGRect, _ done: @escaping @MainActor () -> Void) {
        guard isOn, let l = card.layer else { done(); return }
        let g = CAAnimationGroup(); g.duration = 0.336; g.fillMode = .forwards; g.isRemovedOnCompletion = false
        let fade = CAKeyframeAnimation(keyPath: "opacity"); fade.values = [1, 1, 0]; fade.keyTimes = [0, 0.55, 1]; fade.duration = 0.336
        g.animations = [basic("transform", CATransform3DIdentity, carry(r, card.frame), 0.336, CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)), fade]
        CATransaction.begin(); CATransaction.setCompletionBlock { MainActor.assumeIsolated(done) }
        l.add(g, forKey: "panneau"); CATransaction.commit()
    }
    /// entree-cascade : 40 ms d'écart, 10 points, 460 ms, cinq rangs au plus.
    static func cascade(_ views: [NSView], step: Double = 0.04) {
        guard isOn else { return }
        let now = CACurrentMediaTime()
        for (i, v) in views.enumerated() {
            guard let l = v.layer else { continue }
            let c = CAMediaTimingFunction(controlPoints: 0.2, 0.8, 0.2, 1), g = CAAnimationGroup()
            g.animations = [basic("opacity", 0, l.opacity, 0.46, c), basic("transform.translation.y", 10, 0, 0.46, c)]
            g.duration = 0.46; g.beginTime = l.convertTime(now, from: nil) + Double(min(i, 4)) * step; g.fillMode = .backwards
            l.add(g, forKey: "cascade")
        }
    }
    /// pastille-glissante : 340 ms, étirement de 14 %, léger dépassement.
    static func slide(_ pill: CALayer, to r: CGRect, animated: Bool = true) {
        let from = (pill.presentation() ?? pill).frame
        CATransaction.begin(); CATransaction.setDisableActions(true); pill.frame = r; CATransaction.commit()
        guard isOn, animated, from.width > 0, from != r else { return }
        let vertical = abs(from.midY - r.midY) > abs(from.midX - r.midX)
        let a = vertical ? (from.midY, r.midY) : (from.midX, r.midX), way: CGFloat = a.1 > a.0 ? 1.4 : -1.4
        let move = CAKeyframeAnimation(keyPath: vertical ? "position.y" : "position.x"); move.values = [a.0, (a.0 + a.1) / 2, a.1 + way, a.1]
        let size = CAKeyframeAnimation(keyPath: vertical ? "bounds.size.height" : "bounds.size.width"), l = vertical ? (from.height, r.height) : (from.width, r.width)
        size.values = [l.0, (l.0 + l.1) / 2 * 1.14, l.1, l.1]
        for k in [move, size] { k.keyTimes = [0, 0.42, 0.8, 1]; k.duration = 0.34; k.timingFunctions = [.init(name: .easeIn), .init(name: .easeOut), .init(name: .easeInEaseOut)] }
        let g = CAAnimationGroup(); g.animations = [move, size]; g.duration = 0.34
        pill.add(g, forKey: "pastille")
    }
    /// encre-selection : une onde part du clic (440 ms).
    static func ink(_ v: NSView, at p: CGPoint, _ color: NSColor) {
        guard isOn, let l = v.layer else { return }
        let r = hypot(max(p.x, v.bounds.width - p.x), max(p.y, v.bounds.height - p.y)), dot = CALayer()
        dot.frame = CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r); dot.cornerRadius = r; dot.backgroundColor = color.cgColor
        l.insertSublayer(dot, at: 0)
        // L'élément n'est découpé que le temps de l'onde.
        l.masksToBounds = true
        CATransaction.begin(); CATransaction.setCompletionBlock { [weak l] in l?.masksToBounds = false; dot.removeFromSuperlayer() }
        dot.add(basic("transform.scale", 0.01, 1, 0.44, CAMediaTimingFunction(name: .easeOut)), forKey: "encre")
        CATransaction.commit()
    }
    /// focus-contextuel : ce qui ne répond pas à la recherche s'estompe (260 ms). Sans effets, l'estompage reste, sans fondu : il porte l'information.
    static func dim(_ views: [NSView], _ isDim: (NSView) -> Bool) {
        let changed = views.map { ($0, isDim($0) ? CGFloat(0.24) : 1) }.filter { $0.0.alphaValue != $0.1 }
        guard !changed.isEmpty else { return }
        NSAnimationContext.runAnimationGroup { c in c.duration = isOn ? 0.26 : 0; for (v, a) in changed { v.animator().alphaValue = a } }
    }
    /// repere-nouveaute : une teinte de 14 % pendant 3 s, puis un fondu de 600 ms.
    static func mark(_ v: NSView, _ color: NSColor, radius: CGFloat) {
        guard isOn, let l = v.layer else { return }
        let t = CALayer(); t.frame = v.bounds; t.cornerRadius = radius; t.backgroundColor = color.cgColor; t.opacity = 0
        l.insertSublayer(t, at: 0)
        let k = CAKeyframeAnimation(keyPath: "opacity"); k.values = [0.14, 0.14, 0]; k.keyTimes = [0, 0.83, 1]; k.duration = 3.6
        t.add(k, forKey: "repere")
    }
    /// reordonnement-souple : les voisins s'écartent (260 ms).
    static func shift(_ v: NSView, y: CGFloat) {
        NSAnimationContext.runAnimationGroup { c in
            c.duration = isOn ? 0.26 : 0; c.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.8, 0.2, 1)
            v.animator().setFrameOrigin(NSPoint(x: v.frame.minX, y: y))
        }
    }
}
