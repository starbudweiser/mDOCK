// mDOCK — icône de la barre des menus : clic (fenêtre), clic droit (menu), bulle d'accueil.
import AppKit
import SwiftUI

final class FloatPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { MainActor.assumeIsolated { Presence.shared.closeBubble() } }
}

@MainActor
final class Presence: NSObject {
    static let shared = Presence()
    private var item: NSStatusItem?, bubble: FloatPanel?
    private var m: Model { Model.shared }

    func start() {
        let i = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        i.autosaveName = "mDOCK"
        i.button?.target = self; i.button?.action = #selector(clicked); i.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item = i
        update()
    }
    func update() {
        item?.button?.image = Self.silhouette()
        item?.button?.appearsDisabled = !m.config.enabled
        item?.button?.setAccessibilityLabel(Brand.name); item?.button?.toolTip = Brand.name
    }

    /// Panneau posé sur un Dock : même motif que l'icône de l'appli, sur une grille de 18.
    static func silhouette() -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            NSColor.black.setFill()
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r) }
            let top = box(3, 2, 12, 8.6, 1.6); top.windingRule = .evenOdd
            for y in [3.9, 5.9, 7.9] as [CGFloat] { top.append(box(4.6, y, 2.4, 1, 0.5)); top.append(box(8.4, y, 5, 1, 0.5)) }
            top.fill()
            let dock = box(1, 12, 16, 4.4, 1.5); dock.windingRule = .evenOdd
            for x in [3, 7.8, 12.6] as [CGFloat] { dock.append(box(x, 13.1, 2.4, 2.2, 0.5)) }
            dock.fill()
            return true
        }
        img.isTemplate = true
        return img
    }

    @objc private func clicked() {
        closeBubble()
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true { item?.socleShow(menu()); return }
        if let w = AppDelegate.shared?.window, w.isVisible, w.isKeyWindow { w.performClose(nil) } else { AppDelegate.shared?.showMain() }
    }

    /// Premier lancement : dit où est mDOCK et demande l'autorisation dont il a besoin.
    func hello() {
        guard let anchor = item?.socleAnchor() else { return }
        let width = 320 * Sizes.text, visible = anchor.screen?.visibleFrame ?? .zero
        let x = min(max(anchor.rect.midX - width / 2, visible.minX + 8), visible.maxX - width - 8)
        let host = NSHostingView(rootView: HelloBubble(arrow: anchor.rect.midX - x - width / 2) { login in
            let m = Model.shared
            if !m.config.setupDone { m.config.setupDone = true; if login { m.setLogin(true) } }
            if m.trusted || !Access.byHand { Presence.shared.closeBubble() }     // sinon la marche à suivre reste affichée
            if !m.trusted { m.askAccess() }
        })
        let size = host.fittingSize
        let p = FloatPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .popUpMenu; p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = true; p.hidesOnDeactivate = false; p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]; p.contentView = host
        p.setFrame(NSRect(x: x, y: anchor.rect.minY - 4 - size.height, width: size.width, height: size.height), display: true)
        bubble = p; p.orderFrontRegardless()
    }
    /// Autorisation donnée pendant que la bulle guide : elle le dit et montre la suite.
    func accessChanged() { if bubble != nil, m.trusted { closeBubble(); hello() } }
    func closeBubble() { bubble?.orderOut(nil); bubble?.contentView = nil; bubble = nil }

    func menu() -> NSMenu {
        let menu = NSMenu(); menu.autoenablesItems = false
        menu.add(L.t(m.config.enabled ? "menu.pause" : "menu.resume")) { self.m.config.enabled.toggle() }
        menu.addItem(.separator())
        menu.add(L.t("all.title") + (m.config.shortcut == .off ? "" : "  " + m.config.shortcut.label)) { PanelController.shared.toggleAll() }
        menu.add(L.t("menu.folders")) { AppDelegate.shared?.showMain() }
        menu.add(L.t("settings"), key: ",") { self.m.showSettings = true; AppDelegate.shared?.showMain() }
        menu.add(L.t("menu.update")) { UpdateEngine.shared.checkNow() }
        menu.addItem(.separator())
        menu.add(L.t("menu.about")) { About.show() }
        menu.add(L.t("menu.quit"), key: "q") { NSApp.terminate(nil) }
        return menu
    }
}
