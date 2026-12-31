// mDOCK — contenu d'un dossier : applis, alias et sous-dossiers, avec thème, description et icône à la taille affichée.
import AppKit
import UniformTypeIdentifiers

struct Item: Equatable {
    enum Kind { case app, folder, file }
    let key: String             // identifiant de l'appli, sinon son chemin : c'est lui qu'on retrouve dans les réglages
    let name: String
    let path: String            // élément du dossier, tel qu'affiché
    let target: URL             // ce qui s'ouvre, alias suivi
    let kind: Kind
    let theme: String
    let note: String
    let changed: Double         // date de mise à jour de l'appli
    let documents: Set<String>, extensions: Set<String>

    /// L'appli annonce-t-elle ce type de fichier ? (même règle pour toutes : son Info.plist)
    func opens(_ types: [UTType], _ ext: String) -> Bool {
        if !ext.isEmpty, extensions.contains(ext.lowercased()) { return true }
        return documents.contains { d in guard let t = UTType(d) else { return false }; return t != .data && t != .item && t != .content && types.contains { $0.conforms(to: t) } }
    }
}

final class Catalog {
    static let shared = Catalog()
    private struct Info { let stamp: Double; let id: String?; let category: String?; let documents: Set<String>; let extensions: Set<String>; let schemes: Set<String> }
    private struct Known: Decodable { let t: String; let d: [String] }
    private var infos: [String: Info] = [:]
    private let known: [String: Known] = {
        guard let u = Bundle.main.url(forResource: "applis", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: Known].self, from: d)) ?? [:]
    }()

    /// Contenu du dossier, relu à chaque ouverture ; seul l'Info.plist d'une appli modifiée est rouvert.
    func items(in folder: String, _ c: Config) -> [Item] {
        let fm = FileManager.default, root = URL(fileURLWithPath: folder)
        let urls = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isAliasFileKey, .isDirectoryKey, .isSymbolicLinkKey], options: .skipsHiddenFiles)) ?? []
        return urls.compactMap { item($0, c) }.sorted(by: Self.before)
    }
    /// Dossiers, puis applis, puis fichiers groupés par extension ; par nom dans chaque groupe, comme le Finder (« 2 » avant « 10 »).
    static func before(_ a: Item, _ b: Item) -> Bool {
        func rank(_ i: Item) -> Int { switch i.kind { case .folder: 0; case .app: 1; case .file: 2 } }
        if a.kind != b.kind { return rank(a) < rank(b) }
        if a.kind == .file {
            let x = a.target.pathExtension.lowercased(), y = b.target.pathExtension.lowercased()
            if x != y { return x < y }
        }
        return a.name.localizedStandardCompare(b.name) == .orderedAscending
    }

    private func item(_ url: URL, _ c: Config) -> Item? {
        let file = url.lastPathComponent
        if file.hasPrefix("Icon\r") || file == "Icon" { return nil }     // icône personnalisée du dossier
        let v = try? url.resourceValues(forKeys: [.isAliasFileKey, .isSymbolicLinkKey])
        var target = url
        if v?.isSymbolicLink == true { target = url.resolvingSymlinksInPath() }
        else if v?.isAliasFile == true { target = (try? URL(resolvingAliasFileAt: url, options: [.withoutUI, .withoutMounting])) ?? url }
        let shown = Self.clean(FileManager.default.displayName(atPath: url.path))
        guard target.pathExtension == "app" else {
            let dir = (try? target.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
            return Item(key: target.path, name: shown, path: url.path, target: target, kind: dir ? .folder : .file, theme: "other", note: "", changed: 0, documents: [], extensions: [])
        }
        let i = info(target), key = i.id ?? target.path, k = i.id.flatMap { known[$0] }
        let guess = k?.t ?? Themes.byName(target.deletingPathExtension().lastPathComponent)
            ?? Themes.guess(known: nil, category: i.category, documents: i.documents, schemes: i.schemes)
        let chosen = c.themeOf[key].flatMap { Themes.ids.contains($0) || c.themeNames[$0] != nil ? $0 : nil }
        let row = L.codes.firstIndex(of: L.code) ?? 1
        return Item(key: key, name: shown, path: url.path, target: target, kind: .app, theme: chosen ?? guess, note: c.notes[key] ?? k.map { $0.d[row] } ?? "",
                    changed: i.stamp, documents: i.documents, extensions: i.extensions)
    }
    /// Toutes les applis du Mac (dossiers Applications, deux niveaux), sans doublons ni utilitaires internes.
    func allApps(_ c: Config, roots: [String] = ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"]) -> [Item] {
        var seen = Set<String>(), out: [Item] = []
        func walk(_ dir: URL, _ depth: Int) {
            let urls = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey, .isAliasFileKey], options: .skipsHiddenFiles)) ?? []
            for u in urls.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                if u.pathExtension == "app" {
                    let n = u.deletingPathExtension().lastPathComponent
                    if !Self.isInternal(n), seen.insert(n.lowercased()).inserted, let i = item(u, c), i.kind == .app { out.append(i) }
                } else if depth > 0 {
                    let v = try? u.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                    if v?.isDirectory == true, v?.isSymbolicLink != true { walk(u, depth - 1) }
                }
            }
        }
        for r in roots { walk(URL(fileURLWithPath: r), 2) }
        return out.sorted(by: Self.before)
    }
    static func isInternal(_ name: String) -> Bool {
        name.range(of: "LogiPluginService|nrc_|^ls(editor|interface)|feedback|CleanUp|GCClient|Color Printer|Team Render|c4dpy|^Commandline|Flash Player|Render Engine|Cleaner Tool|Downloader$|[Uu]ninstall|[Dd]ésinstall", options: .regularExpression) != nil
    }
    static func clean(_ s: String) -> String {
        for e in [".app", ".webloc"] where s.hasSuffix(e) { return String(s.dropLast(e.count)) }
        return s
    }

    private func info(_ app: URL) -> Info {
        // Bundle(url:) garderait chaque appli en mémoire : on lit seulement l'Info.plist.
        let plist = app.appendingPathComponent("Contents/Info.plist")
        let stamp = (try? FileManager.default.attributesOfItem(atPath: plist.path)[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        if let old = infos[app.path], old.stamp == stamp { return old }
        let d = NSDictionary(contentsOf: plist) as? [String: Any] ?? [:]
        let docs = d["CFBundleDocumentTypes"] as? [[String: Any]] ?? [], urls = d["CFBundleURLTypes"] as? [[String: Any]] ?? []
        let made = Info(stamp: stamp, id: d["CFBundleIdentifier"] as? String, category: d["LSApplicationCategoryType"] as? String,
                        documents: Set(docs.flatMap { $0["LSItemContentTypes"] as? [String] ?? [] }),
                        extensions: Set(docs.flatMap { $0["CFBundleTypeExtensions"] as? [String] ?? [] }.map { $0.lowercased() }),
                        schemes: Set(urls.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }.map { $0.lowercased() }))
        infos[app.path] = made
        return made
    }

    /// Nombre d'applis d'un dossier (alias compris), sans rien ouvrir : sert au choix automatique de la vue.
    static func countApps(_ folder: String) -> Int {
        let urls = (try? FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: folder), includingPropertiesForKeys: [.isAliasFileKey], options: .skipsHiddenFiles)) ?? []
        return urls.filter { u in
            if u.pathExtension == "app" { return true }
            guard (try? u.resourceValues(forKeys: [.isAliasFileKey]))?.isAliasFile == true else { return false }
            return (try? URL(resolvingAliasFileAt: u, options: [.withoutUI, .withoutMounting]))?.pathExtension == "app"
        }.count
    }
    /// Dossiers dont macOS demande l'accès à l'utilisateur (Téléchargements, iCloud, disques externes…) : jamais lus d'office, sinon
    /// une demande surgirait sans raison. mDOCK ne les ouvre que si l'on choisit une vue pour eux.
    static func isGuarded(_ path: String, home: String = NSHomeDirectory()) -> Bool {
        ["/Downloads", "/Documents", "/Desktop", "/Library", "/Movies", "/Music", "/Pictures"].contains { path == home + $0 || path.hasPrefix(home + $0 + "/") } || path.hasPrefix("/Volumes/") || path.hasPrefix("/Network/")
    }
    /// Applis du dossier, et s'il s'agit bien d'un dossier d'applis : au moins la moitié de son contenu est une appli ou un sous-dossier qui en contient.
    static func survey(_ folder: String) -> (apps: Int, isApps: Bool) {
        let all = (try? FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: folder), includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles))?.filter { !$0.lastPathComponent.hasPrefix("Icon") } ?? []
        let apps = countApps(folder)
        guard !all.isEmpty, all.count <= 400 else { return (apps, apps > all.count / 2) }
        let within = all.filter { $0.pathExtension != "app" && (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true && countApps($0.path) > 0 }.count
        return (apps, (apps + within) * 2 >= all.count)
    }
    /// Au-delà d'une vingtaine d'applis, une grille ne se lit plus d'un coup d'œil : on passe aux tiroirs.
    static func automatic(apps: Int, isApps: Bool = true) -> ViewKind { !isApps ? .apple : apps > 24 ? .drawers : .grid }
}

/// Icônes réduites à la taille affichée : 70 icônes de 40 points tiennent en 2 Mo au plus. Le système peut les reprendre.
final class Icons {
    static let shared = Icons()
    private let cache = NSCache<NSString, CGImage>()
    private init() { cache.totalCostLimit = 24 << 20 }

    private func key(_ path: String, _ px: Int, _ stamp: Double) -> NSString { "\(px)|\(stamp)|\(path)" as NSString }
    func image(_ path: String, points: CGFloat, scale: CGFloat, stamp: Double = 0) -> CGImage? {
        let px = Int((points * scale).rounded()), k = key(path, px, stamp)
        if let hit = cache.object(forKey: k) { return hit }
        return autoreleasepool {
            guard px > 0, let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
            ctx.interpolationQuality = .high
            NSGraphicsContext.saveGraphicsState(); defer { NSGraphicsContext.restoreGraphicsState() }
            NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
            // Toujours tirée de la version 128, celle du Dock : macOS peut habiller autrement la 32 (cadre sombre) et la 256 (fond noir).
            let icon = NSWorkspace.shared.icon(forFile: path); var big = NSRect(x: 0, y: 0, width: max(px, 128), height: max(px, 128))
            if let source = icon.cgImage(forProposedRect: &big, context: nil, hints: nil) { ctx.draw(source, in: CGRect(x: 0, y: 0, width: px, height: px)) }
            else { icon.draw(in: NSRect(x: 0, y: 0, width: px, height: px)) }
            guard let img = ctx.makeImage() else { return nil }
            cache.setObject(img, forKey: k, cost: px * px * 4)
            return img
        }
    }
}
