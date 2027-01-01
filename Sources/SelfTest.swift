// mDOCK — essais automatiques (`--selftest`), captures hors écran (`--capture`) et essais dans la vraie session (`--open`).
import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
enum SelfTest {
    static func item(_ name: String, _ theme: String, _ note: String = "", docs: Set<String> = [], ext: Set<String> = []) -> Item {
        Item(key: "t." + name, name: name, path: "/t/\(name).app", target: URL(fileURLWithPath: "/t/\(name).app"), kind: .app, theme: theme, note: note, changed: 0, documents: docs, extensions: ext)
    }
    static func run() -> Int32 {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { print(ok ? "  ok  \(name)" : "ÉCHEC \(name)"); if !ok { failed += 1 } }
        Model.shared.preview = true

        // Rangement proposé
        func guess(_ c: String? = nil, _ d: Set<String> = [], _ s: Set<String> = [], known: String? = nil) -> String { Themes.guess(known: known, category: c.map { "public.app-category." + $0 }, documents: d, schemes: s) }
        check("thème : appli connue d'abord", guess("games", known: "sound") == "sound")
        check("thème : navigateur", guess("productivity", [], ["https", "http"]) == "web")
        check("thème : catégorie", guess("video") == "video" && guess("puzzle-games") == "game" && guess("utilities") == "tool")
        check("thème : documents", guess(nil, ["public.mpeg-4", "public.movie"]) == "video" && guess(nil, ["public.png"]) == "image" && guess(nil, ["com.adobe.pdf"]) == "text")
        check("thème : inconnu", guess() == "other" && guess("inventée") == "other")
        var c = Config(); c.themeNames["u-1"] = "Clients"; c.themeOrder = ["sound", "u-1", "perdu", "other"]
        let order = Themes.ordered(c)
        check("ordre des thèmes", Array(order.prefix(2)) == ["sound", "u-1"] && order.last == "other" && Set(order).count == order.count && !order.contains("perdu") && order.count == Themes.ids.count + 1)

        check("thème : au nom du fichier", Themes.byName("Adobe After Effects 2027") == "video" && Themes.byName("Xcode") == "code" && Themes.byName("Zzz") == nil)
        check("applis internes écartées", Catalog.isInternal("Uninstall Adobe") && Catalog.isInternal("LogiPluginService") && !Catalog.isInternal("Notes"))
        check("raccourcis", ShortcutChoice.allCases.filter { $0.key == nil } == [.off])
        var sc = Config(); sc.shortcut = .f4
        check("raccourci enregistré", (try? JSONDecoder().decode(Config.self, from: JSONEncoder().encode(sc)))?.shortcut == .f4)

        // Rangées pleines
        for counts in [[10, 8, 6, 10, 6, 3, 5, 8, 5, 6, 3], [1], [40, 2, 2], [3, 3, 3, 3, 3], [70], [5, 1, 30, 12, 7, 2, 2]] { for w in [12, 10, 8, 6, 4] {
            let p = Themes.pack(counts, columns: w)
            check("rangées \(counts.count) thèmes, \(w) colonnes", p.allSatisfy { $0.reduce(0) { $0 + $1.span } == w } && p.flatMap { $0.map(\.index) }.sorted() == Array(counts.indices))
        } }

        // Recherche
        let apps = [item("mTRIM", "video", "Retire les silences"), item("mSILENCE", "care", "Pare-feu"), item("mSOUND", "sound", "Édite l'audio"), item("mVIEW", "image", "Visionneuse")]
        func find(_ q: String) -> [String] { Board.search(apps, q, theme: { ["video": "Vidéo", "care": "Entretien", "sound": "Son", "image": "Image"][$0.theme]! }, launches: { $0.name == "mTRIM" ? 9 : 0 }).map(\.name) }
        check("recherche : nom avant description", find("silence") == ["mSILENCE", "mTRIM"])
        check("recherche : sans accents", find("edite") == ["mSOUND"] && find("VIDEO") == ["mTRIM"])
        check("recherche : plusieurs mots", find("audio son") == ["mSOUND"] && find("zzz").isEmpty)
        check("recherche : les plus lancées d'abord", find("m").first == "mTRIM")

        // Fichier déposé
        let pdf = item("a", "text", docs: ["com.adobe.pdf"]), mkv = item("b", "video", ext: ["mkv"]), any = item("c", "other", docs: ["public.data", "public.item"]), pic = item("d", "image", docs: ["public.image"])
        check("fichier : type exact", pdf.opens([.pdf], "pdf") && !pdf.opens([.png], "png"))
        check("fichier : extension", mkv.opens([], "MKV"))
        check("fichier : type parent", pic.opens([.png], "png"))
        check("fichier : « tout ouvrir » ne compte pas", !any.opens([.png], "png"))

        // Choix de la vue
        check("vue automatique", Catalog.automatic(apps: 70) == .drawers && Catalog.automatic(apps: 24) == .grid && Catalog.automatic(apps: 3, isApps: false) == .apple)
        check("dossiers protégés", ["/Users/a/Downloads", "/Users/a/Library/Mobile Documents/x", "/Volumes/USB/Applis"].allSatisfy { Catalog.isGuarded($0, home: "/Users/a") } && !["/Applications", "/Users/a/Applications/Adobe", "/Users/a/DownloadsX"].contains { Catalog.isGuarded($0, home: "/Users/a") })
        check("préfixe répété", Board.short("Adobe After Effects 2027", in: "Adobe") == "After Effects 2027" && Board.short("Adobe", in: "Adobe") == "Adobe" && Board.short("mVIEW", in: "Adobe") == "mVIEW")

        // Place du panneau
        let scr = CGRect(x: 0, y: 0, width: 3440, height: 1440), vis = CGRect(x: 0, y: 83, width: 3440, height: 1326), tall = CGRect(x: 3440, y: -184, width: 1080, height: 1920)
        let ic = CGRect(x: 1825, y: 5, width: 61, height: 77), room = Placement.room(icon: ic, screen: scr, visible: vis, side: .bottom), f = Placement.frame(CGSize(width: 724, height: 502), icon: ic, room: room, side: .bottom)
        check("panneau centré sur l'icône", Placement.side(icon: ic, screen: scr) == .bottom && abs(f.midX - ic.midX) <= 1 && f.minY == 91)
        let edge = Placement.frame(CGSize(width: 1064, height: 620), icon: CGRect(x: 3380, y: 5, width: 60, height: 77), room: room, side: .bottom)
        check("panneau tenu dans l'écran", edge.maxX <= 3430 && room.contains(edge))
        let l = CGRect(x: 4, y: 700, width: 60, height: 60), rl = Placement.room(icon: l, screen: scr, visible: CGRect(x: 70, y: 0, width: 3370, height: 1409), side: .left)
        let r = CGRect(x: 4447, y: 609, width: 64, height: 48), rr = Placement.room(icon: r, screen: tall, visible: tall, side: .right), fr = Placement.frame(CGSize(width: 724, height: 502), icon: r, room: rr, side: .right)
        check("Dock masqué à droite", Placement.side(icon: r, screen: tall) == .right && fr.maxX == 4439 && tall.contains(fr) && abs(fr.midY - r.midY) <= 1)
        check("Dock à gauche", Placement.side(icon: l, screen: scr) == .left && Placement.frame(CGSize(width: 724, height: 502), icon: l, room: rl, side: .left).minX == 78)
        let it = CGRect(x: 3900, y: -180, width: 60, height: 70), rt = Placement.room(icon: it, screen: tall, visible: CGRect(x: 3440, y: -100, width: 1080, height: 1810), side: .bottom)
        check("écran vertical", Placement.side(icon: it, screen: tall) == .bottom && rt.width == 1060 && rt.minY == -92)

        // Réglages
        let part = try? JSONDecoder().decode(Config.self, from: Data(##"{"enabled":false,"theme":"inconnu","folders":{"/a":"arc","/b":"spirale"},"textScale":9,"zoom":-3}"##.utf8))
        func thing(_ n: String, _ k: Item.Kind) -> Item { Item(key: n, name: n, path: "/" + n, target: URL(fileURLWithPath: "/" + n), kind: k, theme: "other", note: "", changed: 0, documents: [], extensions: []) }
        let mixed = [thing("Zèbre.txt", .file), thing("tiime", .app), thing("Lot 10", .folder), thing("Notes.pdf", .file), thing("été", .app), thing("Lot 2", .folder), thing("archives", .folder), thing("Bilan.txt", .file), thing("LAYA", .app)]
        check("tri : dossiers, applis, fichiers par type", mixed.sorted(by: Catalog.before).map(\.name) == ["archives", "Lot 2", "Lot 10", "été", "LAYA", "tiime", "Notes.pdf", "Bilan.txt", "Zèbre.txt"])
        check("réglages partiels ou abîmés", part?.enabled == false && part?.theme == .auto && part?.folders == ["/a": .arc] && part?.textScale == 1 && part?.zoom == 1 && part?.effects == true)
        check("réglages aller-retour", (try? JSONDecoder().decode(Config.self, from: JSONEncoder().encode(c))) == c)
        check("textes complets : \(L.problems())", L.problems().isEmpty)
        check("textes des thèmes et des vues", Themes.ids.allSatisfy { L.table["theme." + $0] != nil && L.table["short." + $0] != nil } && ViewKind.allCases.allSatisfy { L.table["view." + $0.rawValue] != nil })

        // Vrais panneaux, 4 langues, tailles extrêmes : aucun nom coupé, rien hors de l'écran.
        let folder = ProcessInfo.processInfo.environment["MDOCK_FOLDER"] ?? NSHomeDirectory() + "/Applications/Applications Personnelles"
        let m = Model.shared
        if FileManager.default.fileExists(atPath: folder) {
            for lang in L.codes { for (text, zoom, legible) in [(1.0, 1.0, false), (1.5, 1.0, true), (1.0, 1.5, false), (1.5, 1.0, false)] { for size in [CGSize(width: 3420, height: 1300), CGSize(width: 1060, height: 1700)] {
                m.config.language = lang; m.config.legibleFont = legible; L.force(lang); Fonts.apply(legible)
                let items = Catalog.shared.items(in: folder, m.config)
                for k in [ViewKind.drawers, .blocks, .arc, .grid] {
                    let look = Look(dark: true, zoom: zoom, text: text, scale: 1), b = Board(look: look, title: "Applications Personnelles", path: folder, items: items, kind: k, room: size, running: [], seen: nil, theme: nil, canGoBack: false)
                    let cut = b.cutNames()
                    if !cut.isEmpty { check("\(k) \(lang) texte \(text) taille \(zoom) lisible \(legible) largeur \(Int(size.width)) : coupés \(cut.prefix(4))", false) }
                    if k != .arc, zoom == 1, b.card.frame.width > size.width || b.card.frame.height > size.height { check("\(k) \(lang) texte \(text) : \(b.card.frame.size) dépasse \(size)", false) }
                }
            } } }
            check("panneaux réels, 4 langues et tailles", true)
        }
        m.config = Config()
        if FileManager.default.fileExists(atPath: folder) { Gestures.run(folder, check) }
        m.config = Config()
        check("libellés de l'autorisation conformes à macOS \(Access.renamed())", Access.renamed().isEmpty)
        let two = Board(look: Look(dark: true, zoom: 1, text: 1, scale: 1), title: "T", path: "/T", items: mixed.filter { $0.kind == .app }, kind: .drawers, room: CGSize(width: 1400, height: 1000), running: [], seen: nil, theme: nil, canGoBack: false, views: [.blocks, .drawers])
        check("Dock sur le côté : pas de bouton Arc", two.viewButtons == [.blocks, .drawers])
        check("adresse du volet", Access.pane.absoluteString.hasSuffix("?Privacy_Accessibility") && Access.steps.count == 4)
        // Fenêtre : chaque ligne des réglages tient sur sa largeur.
        for lang in L.codes { for scale in Sizes.texts { for legible in [false, true] {
            m.config.language = lang; m.config.textScale = scale; m.config.legibleFont = legible
            let s = CGFloat(scale); func wide(_ k: String, _ size: CGFloat, _ weight: NSFont.Weight = .regular) -> CGFloat { (L.t(k) as NSString).size(withAttributes: [.font: Fonts.ns(size * s, weight)]).width }
            if wide("set.ax", 13) + 24 + wide("set.axHint", 11.5) + max(wide("set.granted", 13, .semibold), wide("set.grant", 13, .medium) + 26) > 560 * s - 60 { check("set.ax \(lang) \(scale) \(legible)", false) }
            if wide("set.effects", 13) + 24 + wide("set.effectsHint", 11.5) + 38 > 560 * s - 60 { check("set.effects \(lang) \(scale) \(legible)", false) }
            if wide("set.auto", 13) + 54 > 560 * s - 60 { check("set.auto \(lang) \(scale)", false) }
        } } }
        m.config = Config()
        print(failed == 0 ? "Tout est bon." : "\(failed) échec(s).")
        return failed == 0 ? 0 : 1
    }
}

/// Gestes joués dans un vrai panneau, invisible : souris, clavier, dépôt de fichier. Aucune appli n'est lancée.
@MainActor
enum Gestures {
    final class Drop: NSObject, NSDraggingInfo {
        let board: NSPasteboard, at: NSPoint
        init(_ b: NSPasteboard, _ p: NSPoint) { board = b; at = p }
        var draggingDestinationWindow: NSWindow? { nil }; var draggingSourceOperationMask: NSDragOperation { .copy }; var draggingLocation: NSPoint { at }; var draggedImageLocation: NSPoint { at }
        var draggedImage: NSImage? { nil }; var draggingPasteboard: NSPasteboard { board }; var draggingSource: Any? { nil }; var draggingSequenceNumber: Int { 1 }
        func slideDraggedImage(to p: NSPoint) {}; var draggingFormation: NSDraggingFormation = .none; var animatesToDestination = false; var numberOfValidItemsForDrop = 1
        func enumerateDraggingItems(options: NSDraggingItemEnumerationOptions, for v: NSView?, classes: [AnyClass], searchOptions: [NSPasteboard.ReadingOptionKey: Any], using b: @escaping (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {}
        var springLoadingHighlight: NSSpringLoadingHighlight { .none }; func resetSpringLoading() {}
    }
    static func run(_ folder: String, _ check: (String, Bool) -> Void) {
        _ = NSApplication.shared; NSApp.setActivationPolicy(.prohibited); setenv("MDOCK_HIDDEN", "1", 1)
        let m = Model.shared, p = PanelController.shared
        m.config.effects = false; m.config.folders[folder] = .drawers
        let f = DockFolder(name: "Essai", path: folder, frame: CGRect(x: 1800, y: 1358, width: 61, height: 77))
        func wait(_ s: Double = 0.05) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
        func mouse(_ t: NSEvent.EventType, _ q: CGPoint) -> NSEvent { NSEvent.mouseEvent(with: t, location: q, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: p.window?.windowNumber ?? 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)! }
        func hover(_ name: String, _ time: Double = 0.12) { if let q = p.board?.center(of: name) { p.board?.mouseMoved(with: mouse(.mouseMoved, CGPoint(x: q.x, y: q.y - 2))); p.board?.mouseMoved(with: mouse(.mouseMoved, q)) }; wait(time) }
        func click(_ name: String) { guard let q = p.board?.center(of: name), let v = p.window?.contentView?.hitTest(q) else { return }; v.mouseDown(with: mouse(.leftMouseDown, q)); v.mouseUp(with: mouse(.leftMouseUp, q)); wait() }
        func key(_ s: Selector) { p.board?.doCommand(by: s); wait(0.02) }

        p.toggle(f); wait()
        check("gestes : tiroirs ouverts", p.isOpen && p.board?.kind == .drawers && p.board?.shownNames.isEmpty == false)
        let order = p.board?.themeOrder ?? []
        guard order.count > 3 else { p.close(); return }
        hover(order[2]); check("gestes : survol d'un thème", p.board?.themeID == order[2])
        hover(order[3], 0.01); hover(order[1]); check("gestes : thème seulement traversé, ignoré", p.board?.themeID == order[1])
        key(#selector(NSResponder.moveRight(_:))); check("gestes : flèche droite, thème suivant", p.board?.themeID == order[2])
        let first = p.board?.shownNames ?? []
        check("gestes : première appli désignée", p.board?.pickedName == first.first)
        key(#selector(NSResponder.moveDown(_:))); check("gestes : flèche bas", first.count < 2 || p.board?.pickedName == first[1])
        p.board?.setQuery("zzzz"); wait(); check("gestes : recherche sans résultat", p.board?.shownNames.isEmpty == true)
        key(#selector(NSResponder.cancelOperation(_:))); check("gestes : Échap efface d'abord", p.isOpen && p.board?.query == "")
        p.board?.setQuery(first[0]); wait(); check("gestes : recherche par nom", p.board?.pickedName == first[0])
        key(#selector(NSResponder.insertNewline(_:))); check("gestes : Entrée lance", p.launched?.name == first[0] && !p.isOpen)
        for k in [ViewKind.blocks, .arc, .drawers] {
            p.open(f); wait(); click(k.rawValue); check("gestes : bascule vers \(k.rawValue)", k == .drawers || p.board?.kind == k && m.config.folders[folder] == k)
            if k == .arc { hover(order[3]); check("gestes : arc, survol d'un secteur", p.board?.themeID == order[3]) }
            if let n = p.board?.shownNames.last { click(n); check("gestes : clic sur une appli (\(k.rawValue))", p.launched?.name == n && !p.isOpen) }
        }
        // Rangement corrigé, thème déplacé
        p.open(f); wait(); p.choose(.drawers); wait()
        if let i = p.board?.items.first(where: { $0.theme == order[0] }) {
            p.file(i, under: order[1]); wait(); check("gestes : appli rangée ailleurs", p.board?.items.first { $0.key == i.key }?.theme == order[1])
            m.config.themeOf[i.key] = nil; p.refresh()
        }
        if let q = p.board?.center(of: order[0]), let to = p.board?.center(of: order[2]), let v = p.window?.contentView?.hitTest(q) {
            v.mouseDown(with: mouse(.leftMouseDown, q)); for t in [0.1, 0.5, 1.0] { v.mouseDragged(with: mouse(.leftMouseDragged, CGPoint(x: q.x, y: q.y + (to.y - q.y) * t))) }; v.mouseUp(with: mouse(.leftMouseUp, to)); wait()
            check("gestes : thème déplacé", p.board?.themeOrder.prefix(3) == [order[1], order[2], order[0]])
        }
        // Fichier déposé
        let pb = NSPasteboard(name: NSPasteboard.Name("mdock.essai")), pdf = FileManager.default.temporaryDirectory.appendingPathComponent("mdock-essai.pdf")
        try? Data("%PDF-1.4".utf8).write(to: pdf); pb.clearContents(); pb.writeObjects([pdf as NSURL])
        _ = p.board?.draggingEntered(Drop(pb, .zero)); wait()
        let able = p.board?.shownNames ?? []
        check("gestes : fichier PDF, applis capables (\(able.count))", !able.isEmpty && able.count < 20)
        if let n = able.first, let q = p.board?.center(of: n) { let d = Drop(pb, q); check("gestes : dépôt accepté", p.board?.draggingUpdated(d) == .copy); _ = p.board?.performDragOperation(d); check("gestes : dépôt ouvre le fichier", p.launched?.name == n && p.launched?.files == 1) }
        p.open(f); wait(); p.toggle(f); check("gestes : second clic ferme", !p.isOpen)
        // Sous-dossier, et dossier vide
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("mdock-essai-dossier"), sub = root.appendingPathComponent("Dedans")
        try? FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true); try? FileManager.default.createDirectory(at: root.appendingPathComponent("Vide"), withIntermediateDirectories: true)
        try? Data().write(to: sub.appendingPathComponent("note.txt"))
        p.open(DockFolder(name: "Essai", path: root.path, frame: f.frame)); wait(); check("gestes : petit dossier en grille", p.board?.kind == .grid && p.board?.shownNames == ["Dedans", "Vide"])
        click("Dedans"); check("gestes : sous-dossier ouvert", p.board?.shownNames == ["note.txt"] && p.board?.canGoBack == true)
        key(#selector(NSResponder.cancelOperation(_:))); check("gestes : retour au dossier", p.isOpen && p.board?.shownNames == ["Dedans", "Vide"])
        click("Vide"); check("gestes : dossier vide", p.isOpen && p.board?.shownNames.isEmpty == true); p.close()
        check("gestes : fenêtre rendue", p.window == nil && p.board == nil)
    }
}

@MainActor
enum Capture {
    /// Panneau (`drawers`, `blocks`, `arc`, `grid`, suivi de `:recherche` ou `:.ext`), ou fenêtre (`main`, `settings`, `hello`, `about`).
    static func run(_ screen: String, _ theme: String, _ path: String, _ folder: String?) -> Int32 {
        _ = NSApplication.shared; NSApp.setActivationPolicy(.prohibited)
        let env = ProcessInfo.processInfo.environment, m = Model.shared
        m.preview = true
        var c = env["MDOCK_REAL"] != nil ? Config.load() : Config()
        c.theme = theme == "sand" ? .light : .dark; c.textScale = env["MDOCK_TEXT"].flatMap(Double.init) ?? 1; c.zoom = env["MDOCK_ZOOM"].flatMap(Double.init) ?? 1; c.legibleFont = env["MDOCK_LEGIBLE"] != nil; c.language = env["MDOCK_LANG"] ?? "fr"
        c.effects = screen == "settings"      // panneaux figés ; la feuille de réglages montre le réglage de départ
        m.config = c; m.usage = env["MDOCK_REAL"] != nil ? Usage.load() : Usage(); m.trusted = env["MDOCK_UNTRUSTED"] == nil; m.partial = env["MDOCK_UNTRUSTED"] == "partial"; m.atLogin = true
        Socle.brand(Brand.name, color: Brand.color); m.applyTheme()
        let hidden = Set((env["MDOCK_SKIP"] ?? "").split(separator: ",").map(String.init))      // captures publiques : applis à taire
        let part = screen.split(separator: ":", maxSplits: 1).map(String.init), scale: CGFloat = CGFloat(env["MDOCK_SCALE"].flatMap(Double.init) ?? 2)
        if let kind = ViewKind(rawValue: part[0] == "all" ? "drawers" : part[0]) {
            let all = part[0] == "all", dir = all ? Board.allPath : folder ?? NSHomeDirectory() + "/Applications/Applications Personnelles", look = Look(dark: theme != "sand", zoom: CGFloat(c.zoom), text: CGFloat(c.textScale), scale: scale)
            let b = Board(look: look, title: env["MDOCK_TITLE"] ?? (dir as NSString).lastPathComponent, path: dir, items: (all ? Catalog.shared.allApps(c, roots: env["MDOCK_ROOTS"].map { $0.split(separator: ":").map(String.init) } ?? ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"]) : Catalog.shared.items(in: dir, c)).filter { !hidden.contains($0.key) && !hidden.contains($0.name) }, kind: kind, room: CGSize(width: 3420, height: 1300), running: m.running, seen: nil, theme: env["MDOCK_THEME"], canGoBack: false, views: all ? [] : ViewKind.themed)
            if part.count > 1 { b.setQuery(part[1]) }
            let margin: CGFloat = 30, size = CGSize(width: b.card.frame.width + 2 * margin, height: b.card.frame.height + 2 * margin)
            b.frame = CGRect(origin: .zero, size: size); b.card.setFrameOrigin(CGPoint(x: margin, y: margin))
            let w = NSWindow(contentRect: b.frame, styleMask: .borderless, backing: .buffered, defer: false)
            w.appearance = NSAppearance(named: theme == "sand" ? .aqua : .darkAqua); w.contentView = b
            b.layer?.backgroundColor = NSColor(hex: theme == "sand" ? "#a9a28f" : "#59616a").cgColor
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            guard let ctx = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let l = b.layer else { return 1 }
            ctx.scaleBy(x: scale, y: scale)
            if l.contentsAreFlipped() { ctx.translateBy(x: 0, y: size.height); ctx.scaleBy(x: 1, y: -1) }
            l.render(in: ctx)
            return save(ctx.makeImage().map { NSBitmapImageRep(cgImage: $0) }, path, "\(screen) \(theme) \(Int(b.card.frame.width)) × \(Int(b.card.frame.height))")
        }
        m.setFolders(m.trusted ? DockAX.folders().map(FolderRow.read) : [])
        if env["MDOCK_TITLE"] != nil {     // captures publiques : dossiers d'exemple
            let home = NSHomeDirectory(), names = ["fr": ["Applications", "Utilitaires", "Téléchargements", "Documents", "Films", "Images"], "en": ["Applications", "Utilities", "Downloads", "Documents", "Movies", "Pictures"]][c.language] ?? []
            m.setFolders(zip(names, [("/Applications", 64, true), ("/System/Applications/Utilities", 18, true), (home + "/Downloads", 0, false), (home + "/Documents", 0, false), (home + "/Movies", 0, false), (home + "/Pictures", 0, false)]).map { FolderRow(name: $0, path: $1.0, apps: $1.1, isApps: $1.2) })
        }
        m.showSettings = screen == "settings"
        Sizes.measure()
        let view: NSView
        switch screen {
        case "hello": view = NSHostingView(rootView: HelloBubble { _ in })
        case "about": view = About.makeWindow().contentView!
        default: view = NSHostingView(rootView: RootView().frame(width: Sizes.base.width, height: Sizes.base.height))
        }
        if screen != "about" { view.frame = NSRect(origin: .zero, size: view.fittingSize) }
        let w = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.appearance = NSAppearance(named: theme == "sand" ? .aqua : .darkAqua); w.contentView = view
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width * 2), pixelsHigh: Int(view.bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return 1 }
        rep.size = view.bounds.size; view.cacheDisplay(in: view.bounds, to: rep)
        if ["main", "settings"].contains(screen), let ctx = NSGraphicsContext(bitmapImageRep: rep) {     // boutons de fenêtre : dessinés par macOS, absents hors écran
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ctx
            for (x, color) in [(27.0, "#ff5f57"), (50, "#febc2e"), (73, "#28c840")] { NSColor(hex: color).setFill(); NSBezierPath(ovalIn: NSRect(x: x - 7, y: view.bounds.height - 26 - 7, width: 14, height: 14)).fill() }
            NSGraphicsContext.restoreGraphicsState()
        }
        return save(rep, path, "\(screen) \(theme) \(Int(view.bounds.width)) × \(Int(view.bounds.height))")
    }
    private static func save(_ rep: NSBitmapImageRep?, _ path: String, _ said: String) -> Int32 {
        do { try rep?.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) } catch { print(error); return 1 }
        print(said); return 0
    }
}

/// `--open <dossier>` : ouvre le panneau d'un dossier du Dock sans clic. Avec MDOCK_CYCLE=n, l'ouvre et le ferme n fois en notant la mémoire.
@MainActor
enum Trial {
    /// `--smooth <dossier> <x,y,l,h>` : joue les animations d'un dossier depuis une icône imaginaire (repère global, haut gauche), sans clavier
    /// ni clic, et note le début et la durée de chacune (temps système). Mesuré de l'extérieur par dev/tools/fluidite.swift.
    static func smooth(_ path: String, _ at: String) {
        let n = at.split(separator: ",").compactMap { Double($0) }, m = Model.shared, p = PanelController.shared
        guard n.count == 4 else { exit(1) }
        m.preview = true; m.config = Config(); m.config.folders[path] = .drawers; m.applyTheme()
        let f = DockFolder(name: (path as NSString).lastPathComponent, path: path, frame: CGRect(x: n[0], y: n[1], width: n[2], height: n[3]))
        func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
        func play(_ name: String, _ length: Double, _ act: () -> Void) { let t = CACurrentMediaTime(); act(); CATransaction.flush(); let set = CACurrentMediaTime(); print(String(format: "%@ %.6f %.6f %.1f", name, t, set + length, (set - t) * 1000)); wait(length + 0.45) }
        wait(1)
        for _ in 0..<4 {
            play("ouverture", 0.62) { p.open(f, drag: true) }
            play("tiroir", 0.62) { p.board?.doCommand(by: #selector(NSResponder.moveRight(_:))) }
            play("tiroir", 0.62) { p.board?.doCommand(by: #selector(NSResponder.moveRight(_:))) }
            play("quartiers", 0.62) { p.choose(.blocks) }
            play("recherche", 0.26) { p.board?.setQuery("vid") }
            play("effacer", 0.26) { p.board?.setQuery("") }
            if p.board?.viewButtons.contains(.arc) == true { play("arc", 0.62) { p.choose(.arc) } }
            play("tiroirs", 0.62) { p.choose(.drawers) }
            play("fermeture", 0.336) { p.close() }
        }
        exit(0)
    }
    static func memory() -> Double {
        var i = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
        return r == KERN_SUCCESS ? Double(i.phys_footprint) / 1_048_576 : -1
    }
    static func open(_ name: String) {
        guard let f = name == Board.allPath ? DockFolder(name: L.t("all.title"), path: Board.allPath, frame: .zero) : DockAX.folders().first(where: { $0.name == name }) else { Trace.log("dossier absent du Dock : \(name)"); return }
        let n = ProcessInfo.processInfo.environment["MDOCK_CYCLE"].flatMap(Int.init) ?? 0
        Trace.log(String(format: "au départ : %.1f Mo", memory()))
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { MainActor.assumeIsolated { n == 0 ? PanelController.shared.open(f) : cycle(f, 1, n) } }
    }
    private static func cycle(_ f: DockFolder, _ i: Int, _ n: Int) {
        let p = PanelController.shared
        p.open(f)
        if i == 1 || i % 10 == 0 { Trace.log(String(format: "%d : %.0f ms, %.1f Mo", i, p.lastOpening, memory())) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { MainActor.assumeIsolated { p.close() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { MainActor.assumeIsolated { i < n ? cycle(f, i + 1, n) : Trace.log(String(format: "fini : %.1f Mo", memory())) } }
    }
}

extension NSColor {
    convenience init(hex: String) {
        let v = UInt32(hex.dropFirst(), radix: 16) ?? 0
        self.init(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
    }
}
