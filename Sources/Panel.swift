// mDOCK — fenêtre du panneau : place, ouverture, fermeture, lancement. Rien n'est gardé une fois fermé, hors le cache d'icônes.
import AppKit

final class BoardWindow: NSPanel {
    override var canBecomeKey: Bool { true }
}

enum Side { case bottom, left, right }

/// Place du panneau au-dessus (ou à côté) de l'icône du Dock. Logique pure, en coordonnées AppKit.
enum Placement {
    static func side(icon: CGRect, screen: CGRect) -> Side {
        let d = [(Side.bottom, icon.minY - screen.minY), (.left, icon.minX - screen.minX), (.right, screen.maxX - icon.maxX)]
        return d.min { $0.1 < $1.1 }!.0
    }
    /// Zone où le panneau peut s'étendre, Dock et barre des menus exclus.
    static func room(icon: CGRect, screen: CGRect, visible: CGRect, side: Side) -> CGRect {
        let gap: CGFloat = 8; var r = screen.intersection(CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: visible.maxY - screen.minY))
        switch side {
        case .bottom: let y = max(icon.maxY, visible.minY) + gap; r = CGRect(x: r.minX + 10, y: y, width: r.width - 20, height: r.maxY - y - 10)
        case .left: let x = max(icon.maxX, visible.minX) + gap; r = CGRect(x: x, y: r.minY + 10, width: r.maxX - x - 10, height: r.height - 20)
        case .right: let x = min(icon.minX, visible.maxX) - gap; r = CGRect(x: r.minX + 10, y: r.minY + 10, width: x - r.minX - 10, height: r.height - 20)
        }
        return r
    }
    static func frame(_ size: CGSize, icon: CGRect, room r: CGRect, side: Side) -> CGRect {
        func fit(_ v: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { max(a, min(v, max(a, b))).rounded() }
        switch side {
        case .bottom: return CGRect(origin: CGPoint(x: fit(icon.midX - size.width / 2, r.minX, r.maxX - size.width), y: r.minY), size: size)
        case .left: return CGRect(origin: CGPoint(x: r.minX, y: fit(icon.midY - size.height / 2, r.minY, r.maxY - size.height)), size: size)
        case .right: return CGRect(origin: CGPoint(x: r.maxX - size.width, y: fit(icon.midY - size.height / 2, r.minY, r.maxY - size.height)), size: size)
        }
    }
}

@MainActor
final class PanelController: NSObject, NSWindowDelegate {
    static let shared = PanelController()
    private(set) var window: BoardWindow?, board: Board?
    private var folder: DockFolder?, trail: [(title: String, path: String)] = []
    private var icon = CGRect.zero, screen: NSScreen?, side = Side.bottom, outside: Any?, release: Any?
    private var byDrag = false, closing = false
    private var m: Model { Model.shared }
    var isOpen: Bool { window != nil && !closing }
    /// Dernière durée entre le clic et l'affichage, en millisecondes (essais).
    private(set) var lastOpening = 0.0

    /// Panneau de toutes les applis : au centre de l'écran du pointeur, sans icône du Dock.
    func toggleAll() { toggle(DockFolder(name: L.t("all.title"), path: Board.allPath, frame: .zero)) }
    private var isAll: Bool { folder?.path == Board.allPath }
    private static func shrunk(_ r: CGRect) -> CGRect { r.insetBy(dx: r.width * 0.02, dy: r.height * 0.02).offsetBy(dx: 0, dy: -r.height * 0.02) }
    func toggle(_ f: DockFolder) { if isOpen, folder?.path == f.path { close() } else { open(f) } }
    func openForDrag(_ f: DockFolder) { guard !isOpen else { return }; open(f, drag: true) }

    func open(_ f: DockFolder, drag: Bool = false) {
        let start = CFAbsoluteTimeGetCurrent()
        discard()
        let top = NSScreen.screens.first?.frame.maxY ?? 0
        icon = CGRect(x: f.frame.minX, y: top - f.frame.maxY, width: f.frame.width, height: f.frame.height)
        let at = CGPoint(x: icon.midX, y: icon.midY)
        let all = f.path == Board.allPath, probe = all ? NSEvent.mouseLocation : at
        guard let s = NSScreen.screens.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(probe) }) ?? NSScreen.main else { return }
        screen = s; side = Placement.side(icon: icon, screen: s.frame); folder = f; byDrag = drag
        trail = [(f.name, f.path)]
        let w = BoardWindow(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        w.level = .popUpMenu; w.isOpaque = false; w.backgroundColor = .clear; w.hasShadow = false; w.hidesOnDeactivate = false; w.isReleasedWhenClosed = false
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]; w.acceptsMouseMovedEvents = true; w.animationBehavior = .none
        w.title = "mDOCK · " + f.name; w.delegate = self
        window = w; closing = false
        lay(theme: nil, from: all ? nil : icon)
        if Trace.hidden { w.alphaValue = 0; w.ignoresMouseEvents = true; w.orderFrontRegardless() } else if drag { w.orderFrontRegardless() } else { w.makeKeyAndOrderFront(nil); board?.focusField() }
        CATransaction.flush()
        lastOpening = (CFAbsoluteTimeGetCurrent() - start) * 1000
        if Trace.on { Trace.log(String(format: "ouverture %@ : %.0f ms", f.name, lastOpening)) }
        outside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in MainActor.assumeIsolated { PanelController.shared.close() } }
        if drag { release = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { MainActor.assumeIsolated { if PanelController.shared.byDrag { PanelController.shared.close() } } } } }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(spaceChanged), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        m.usage.seen[f.path] = Date().timeIntervalSince1970; m.saveUsage()
    }

    /// Construit le contenu et cale la fenêtre dessus. `from` : rectangle d'où part l'animation (icône, ou panneau précédent).
    private func lay(theme: String?, from: CGRect?, query: String = "", refreshing: Bool = false) {
        guard let window, let screen, let here = trail.last, let folder else { return }
        let c = m.config, room = isAll ? screen.visibleFrame.insetBy(dx: 12, dy: 12) : Placement.room(icon: icon, screen: screen.frame, visible: screen.visibleFrame, side: side)
        let items = isAll ? Catalog.shared.allApps(c) : Catalog.shared.items(in: here.path, c), nested = trail.count > 1
        var kind = nested ? Catalog.automatic(apps: items.count) : m.config.folders[folder.path] ?? Catalog.automatic(apps: items.filter { $0.kind == .app }.count)
        if kind == .apple { kind = .grid }
        if isAll { kind = .drawers }
        if kind == .arc && side != .bottom { kind = .drawers }        // l'arc s'appuie sur un Dock en bas
        var zoom = CGFloat(c.zoom)
        func make(_ z: CGFloat, _ k: ViewKind) -> Board {
            Board(look: Look(dark: m.isDark, zoom: z, text: CGFloat(c.textScale), scale: screen.backingScaleFactor), title: here.title, path: here.path, items: items, kind: k, room: room.size,
                  running: m.running, seen: m.usage.seen[folder.path], theme: theme ?? m.lastTheme[here.path], canGoBack: nested, views: isAll ? [] : views)
        }
        var b = make(zoom, kind)
        // Trop grand pour l'écran (petit écran, texte et interface agrandis) : on réduit, jamais on ne coupe.
        while (b.card.frame.width > room.width || b.card.frame.height > room.height) && zoom > 0.6 { zoom -= 0.1; b = make(zoom, kind) }
        let size = b.card.frame.size
        let frame = isAll ? CGRect(x: (room.midX - size.width / 2).rounded(), y: (room.midY - size.height / 2).rounded(), width: size.width, height: size.height) : Placement.frame(size, icon: icon, room: room, side: side)
        let start = from ?? (isAll && !refreshing ? Self.shrunk(frame) : frame)
        let all = frame.insetBy(dx: -46, dy: -46).union(start).integral
        b.card.setFrameOrigin(CGPoint(x: frame.minX - all.minX, y: all.maxY - frame.maxY))
        window.setFrame(all, display: false)
        b.frame = CGRect(origin: .zero, size: all.size); b.autoresizingMask = [.width, .height]
        window.contentView = b; board = b
        if !query.isEmpty { b.setQuery(query) }
        if refreshing { return }
        if from != nil || isAll { Motion.grow(b.card, from: CGRect(x: start.minX - all.minX, y: all.maxY - start.maxY, width: start.width, height: start.height)) }
        Motion.cascade(b.entrance, step: b.kind == .arc ? 0.02 : 0.04)
    }
    private var shown: CGRect? { guard let window, let board else { return nil }; let f = board.card.frame; return CGRect(x: window.frame.minX + f.minX, y: window.frame.maxY - f.maxY, width: f.width, height: f.height) }

    /// Change de vue. Le choix est retenu pour ce dossier, sauf passage ponctuel (« +N » de l'arc).
    func choose(_ k: ViewKind, keep: Bool = true) {
        guard let folder, let board, board.kind != k else { return }
        let q = board.query, r = shown, theme = board.themeID, old = m.config.folders[folder.path]
        m.config.folders[folder.path] = k
        lay(theme: theme, from: r, query: q); self.board?.focusField()
        if !keep { m.config.folders[folder.path] = old }
    }
    /// L'arc s'appuie sur un Dock en bas : ailleurs, il n'est pas proposé.
    private var views: [ViewKind] { ViewKind.themed.filter { side == .bottom || $0 != .arc } }
    func cycle(_ d: Int) {
        guard let k = board?.kind, trail.count == 1 else { return }
        let all = views, i = all.firstIndex(of: k) ?? 0
        choose(all[(i + d + all.count) % all.count])
    }
    func enter(_ i: Item) { let r = shown; trail.append((i.name, i.target.path)); lay(theme: nil, from: r); board?.focusField() }
    func back() { guard trail.count > 1 else { return }; let r = shown; trail.removeLast(); lay(theme: nil, from: r); board?.focusField() }
    func refresh() { guard isOpen else { return }; let t = board?.themeID; lay(theme: t, from: nil, refreshing: true); board?.focusField() }

    func file(_ i: Item, under theme: String) { m.config.themeOf[i.key] = theme; refresh() }
    /// Question courte (nom de thème, description), centrée sur l'écran du panneau, puis retour au panneau.
    func ask(_ title: String, _ value: String, _ done: (String) -> Void) {
        let f = folder; discard()
        let a = NSAlert(); a.messageText = title; a.addButton(withTitle: L.t("ok")); a.addButton(withTitle: L.t("cancel"))
        let t = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24)); t.stringValue = value; a.accessoryView = t; a.window.initialFirstResponder = t
        NSApp.activate(ignoringOtherApps: true)
        let ok = a.runCenteredOnAppWindow() == .alertFirstButtonReturn, v = t.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if ok, !v.isEmpty { done(String(v.prefix(60))) }
        if let f { open(f) }
    }

    /// Essais : ce qui aurait été lancé.
    private(set) var launched: (name: String, files: Int)?
    func launch(_ i: Item, with files: [URL] = []) {
        byDrag = false
        if m.preview { launched = (i.name, files.count); close(); return }
        let c = NSWorkspace.OpenConfiguration(); c.activates = true
        let failed: (Error?) -> Void = { e in guard let e else { return }; NSLog("mDOCK : \(i.name) ne s'ouvre pas : \(e.localizedDescription)"); DispatchQueue.main.async { NSSound.beep() } }
        if i.kind != .app { NSWorkspace.shared.open(i.target) }
        else if files.isEmpty { NSWorkspace.shared.openApplication(at: i.target, configuration: c) { _, e in failed(e) } }
        else { NSWorkspace.shared.open(files, withApplicationAt: i.target, configuration: c) { _, e in failed(e) } }
        if i.kind == .app, m.running.contains(i.key) { m.noteLaunch(i.key) }        // déjà ouverte : macOS n'annoncera pas de lancement
        DispatchQueue.main.asyncAfter(deadline: .now() + (Motion.isOn ? 0.22 : 0)) { MainActor.assumeIsolated { self.close() } }
    }

    // MARK: Fermer

    @objc private func spaceChanged() { close() }
    func windowDidResignKey(_ n: Notification) { if !byDrag, n.object as? NSWindow === window { close() } }

    func close() {
        guard isOpen, let window, let board else { return }
        closing = true; stopWatching()
        if let id = trail.last?.path { m.lastTheme[id] = board.themeID }
        let to = isAll ? Self.shrunk(shown ?? icon) : icon
        let r = CGRect(x: to.minX - window.frame.minX, y: window.frame.maxY - to.maxY, width: to.width, height: to.height)
        window.ignoresMouseEvents = true
        Motion.shrink(board.card, to: r) { [weak self, weak window] in if self?.window === window { self?.discard() } }
    }
    private func stopWatching() {
        for x in [outside, release].compactMap({ $0 }) { NSEvent.removeMonitor(x) }; outside = nil; release = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self, name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
    }
    /// Fin du panneau : la fenêtre et ses images sont rendues au système.
    private func discard() {
        stopWatching()
        window?.delegate = nil; window?.orderOut(nil); window?.contentView = nil; window = nil; board = nil; closing = false; byDrag = false
    }
}

/// Journal d'essai, seulement avec MDOCK_TRACE.
enum Trace {
    static let on = ProcessInfo.processInfo.environment["MDOCK_TRACE"] != nil
    /// Essais répétés sans rien montrer ni prendre le clavier.
    static let hidden = ProcessInfo.processInfo.environment["MDOCK_HIDDEN"] != nil
    static func log(_ s: String) { FileHandle.standardError.write(Data((s + "\n").utf8)) }
}
