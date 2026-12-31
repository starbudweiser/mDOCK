// mDOCK — lit les dossiers du Dock d'Apple (accessibilité) et intercepte le clic sur ceux qu'il sait ouvrir.
// Rien n'est modifié dans le Dock : mDOCK quitté, ou arrêté net, le Dock d'Apple répond comme avant.
import AppKit
import ApplicationServices
import os

struct DockFolder: Equatable {
    let name: String, path: String
    var frame: CGRect       // repère global, origine en haut à gauche de l'écran principal
}

enum DockAX {
    private static func value(_ e: AXUIElement, _ k: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success ? v : nil }
    /// L'élément du Dock, avec un délai court : un Dock qui ne répond pas ne doit jamais retenir un clic.
    static func dock(timeout: Float) -> AXUIElement? {
        guard let p = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier else { return nil }
        let e = AXUIElementCreateApplication(p); AXUIElementSetMessagingTimeout(e, timeout); return e
    }
    static func folder(_ e: AXUIElement) -> DockFolder? {
        guard value(e, "AXSubrole") as? String == "AXFolderDockItem", let url = value(e, "AXURL") as? URL else { return nil }
        var o = CGPoint.zero, s = CGSize.zero
        guard let p = value(e, "AXPosition"), let z = value(e, "AXSize") else { return nil }
        AXValueGetValue(p as! AXValue, .cgPoint, &o); AXValueGetValue(z as! AXValue, .cgSize, &s)
        return DockFolder(name: value(e, "AXTitle") as? String ?? url.lastPathComponent, path: url.path, frame: CGRect(origin: o, size: s))
    }
    static func folders() -> [DockFolder] {
        guard let d = dock(timeout: 1), let lists = value(d, "AXChildren") as? [AXUIElement] else { return [] }
        return lists.flatMap { value($0, "AXChildren") as? [AXUIElement] ?? [] }.compactMap(folder)
    }
    static func folder(at p: CGPoint, in dock: AXUIElement) -> DockFolder? {
        var e: AXUIElement?
        guard AXUIElementCopyElementAtPosition(dock, Float(p.x), Float(p.y), &e) == .success, let e, let f = folder(e), f.frame.contains(p) else { return nil }
        return f
    }
}

/// Écoute des clics, sur son propre fil : il dort entre deux clics, et une fenêtre occupée ne ralentit jamais la souris.
final class DockWatcher: @unchecked Sendable {
    static let shared = DockWatcher()
    private struct State { var handled: [String: Bool] = [:]; var edges: [CGRect] = [] }     // dossier → ouvert par mDOCK, ou laissé au Dock
    private let state = OSAllocatedUnfairLock(initialState: State())
    private static let mark: Int64 = 0x6D44_4F43       // événement rejoué par mDOCK : à laisser passer

    // Propres au fil d'écoute
    private var loop: CFRunLoop?
    private var down: CFMachPort?, follow: CFMachPort?, drag: CFMachPort?
    private var dock: AXUIElement?, dockPID: pid_t = 0
    private var pending: (folder: DockFolder, event: CGEvent, at: CGPoint)?
    private var hold: CFRunLoopTimer?
    private var dragCount = 0, lastDragLook = 0.0, over: String?, stay: CFRunLoopTimer?, openedByDrag = false

    var isRunning: Bool { loop != nil }

    func update(_ handled: [String: Bool]) { state.withLock { $0.handled = handled } }
    func screensChanged() {
        // Bandes où le Dock peut se trouver : 160 points le long des bords, de quoi couvrir la plus grande taille d'icône.
        var n: UInt32 = 0; CGGetActiveDisplayList(0, nil, &n)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(n)); CGGetActiveDisplayList(n, &ids, &n)
        let e = ids.map(CGDisplayBounds).flatMap { b in [CGRect(x: b.minX, y: b.maxY - 160, width: b.width, height: 160), CGRect(x: b.minX, y: b.minY, width: 160, height: b.height), CGRect(x: b.maxX - 160, y: b.minY, width: 160, height: b.height)] }
        state.withLock { $0.edges = e }
    }

    /// Démarre l'écoute. Faux sans l'autorisation d'accessibilité.
    @discardableResult func start() -> Bool {
        guard loop == nil else { return true }
        guard Access.state == .full else { return false }
        screensChanged()
        let ready = DispatchSemaphore(value: 0); var ok = false
        let t = Thread { [self] in
            ok = install(); loop = ok ? CFRunLoopGetCurrent() : nil
            ready.signal()
            if ok { CFRunLoopRun() }
        }
        t.name = "mDOCK clics"; t.qualityOfService = .userInteractive; t.stackSize = 256 << 10
        t.start(); ready.wait()
        return ok
    }
    func stop() {
        guard let l = loop else { return }
        CFRunLoopPerformBlock(l, CFRunLoopMode.commonModes.rawValue) { [self] in
            replay()
            for p in [down, follow, drag].compactMap({ $0 }) { CGEvent.tapEnable(tap: p, enable: false); CFMachPortInvalidate(p) }
            down = nil; follow = nil; drag = nil
            CFRunLoopStop(l)
        }
        CFRunLoopWakeUp(l); loop = nil
    }

    private func install() -> Bool {
        let me = Unmanaged.passUnretained(self).toOpaque()
        func tap(_ types: [CGEventType], _ options: CGEventTapOptions, _ call: @escaping CGEventTapCallBack) -> CFMachPort? {
            guard let p = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: options, eventsOfInterest: types.reduce(0) { $0 | 1 << $1.rawValue }, callback: call, userInfo: me) else { return nil }
            CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, p, 0), .commonModes)
            return p
        }
        down = tap([.leftMouseDown], .defaultTap) { _, type, e, me in Unmanaged<DockWatcher>.fromOpaque(me!).takeUnretainedValue().pressed(type, e) }
        follow = tap([.leftMouseDragged, .leftMouseUp], .defaultTap) { _, type, e, me in Unmanaged<DockWatcher>.fromOpaque(me!).takeUnretainedValue().followed(type, e) }
        drag = tap([.leftMouseDragged], .listenOnly) { _, type, e, me in Unmanaged<DockWatcher>.fromOpaque(me!).takeUnretainedValue().dragged(type, e); return Unmanaged.passUnretained(e) }
        guard down != nil, let follow else { return false }
        CGEvent.tapEnable(tap: follow, enable: false)
        return true
    }

    private func near(_ p: CGPoint) -> Bool { state.withLock { s in s.edges.contains { $0.contains(p) } } }
    private func folder(at p: CGPoint) -> DockFolder? {
        if dock == nil || kill(dockPID, 0) != 0 {        // premier clic, ou Dock relancé
            dock = DockAX.dock(timeout: 0.15); if let d = dock { AXUIElementGetPid(d, &dockPID) }
        }
        guard let d = dock, let f = DockAX.folder(at: p, in: d) else { return nil }
        if let known = state.withLock({ $0.handled[f.path] }) { return known ? f : nil }
        // Dossier tout juste posé dans le Dock : décidé sur-le-champ, puis la liste est relue.
        let row = FolderRow.read(f), mine = Catalog.automatic(apps: row.apps, isApps: row.isApps) != .apple
        state.withLock { $0.handled[f.path] = mine }
        DispatchQueue.main.async { MainActor.assumeIsolated { Model.shared.readDock() } }
        return mine ? f : nil
    }

    private func pressed(_ type: CGEventType, _ e: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { if let down { CGEvent.tapEnable(tap: down, enable: true) }; return Unmanaged.passUnretained(e) }
        dragCount = NSPasteboard(name: .drag).changeCount; leave(); openedByDrag = false
        // ⌘, ⌥, ⌃ ou ⇧ : le Dock d'Apple garde ses propres gestes.
        guard e.getIntegerValueField(.eventSourceUserData) != Self.mark, e.flags.intersection([.maskCommand, .maskAlternate, .maskControl, .maskShift]).isEmpty,
              near(e.location), let f = folder(at: e.location), let copy = e.copy(), let follow else { return Unmanaged.passUnretained(e) }
        pending = (f, copy, e.location)
        CGEvent.tapEnable(tap: follow, enable: true)
        // Appui prolongé : le Dock reprend la main pour son menu.
        hold = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.45, 0, 0, 0) { [weak self] _ in self?.replay() }
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), hold, .commonModes)
        return nil
    }
    private func followed(_ type: CGEventType, _ e: CGEvent) -> Unmanaged<CGEvent>? {
        guard type == .leftMouseDragged || type == .leftMouseUp, let p = pending else { return Unmanaged.passUnretained(e) }
        if type == .leftMouseDragged {
            if hypot(e.location.x - p.at.x, e.location.y - p.at.y) > 5 { replay() } else { return nil }
            return Unmanaged.passUnretained(e)
        }
        let f = p.folder
        clear()
        DispatchQueue.main.async { MainActor.assumeIsolated { PanelController.shared.toggle(f) } }
        return nil
    }
    /// Rend au Dock l'appui retenu : déplacement d'une icône ou appui prolongé.
    private func replay() {
        guard let p = pending else { return }
        clear()
        p.event.setIntegerValueField(.eventSourceUserData, value: Self.mark)
        p.event.post(tap: .cgSessionEventTap)
    }
    private func clear() {
        pending = nil
        if let hold { CFRunLoopTimerInvalidate(hold) }; hold = nil
        if let follow { CGEvent.tapEnable(tap: follow, enable: false) }
    }

    /// Un fichier tenu un tiers de seconde sur un dossier du Dock ouvre le panneau.
    private func dragged(_ type: CGEventType, _ e: CGEvent) {
        if type == .tapDisabledByTimeout { if let drag { CGEvent.tapEnable(tap: drag, enable: true) }; return }
        guard !openedByDrag, near(e.location) else { return }
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastDragLook > 0.08 else { return }
        lastDragLook = now
        guard NSPasteboard(name: .drag).changeCount != dragCount, let f = folder(at: e.location) else { leave(); return }
        guard over != f.path else { return }
        leave(); over = f.path
        // Minuterie unique, car une souris immobile n'envoie plus rien.
        stay = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.33, 0, 0, 0) { [weak self] _ in
            guard let self, self.over == f.path, CGEventSource.buttonState(.combinedSessionState, button: .left) else { return }
            self.openedByDrag = true
            DispatchQueue.main.async { MainActor.assumeIsolated { PanelController.shared.openForDrag(f) } }
        }
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), stay, .commonModes)
    }
    private func leave() { over = nil; if let stay { CFRunLoopTimerInvalidate(stay) }; stay = nil }
}
