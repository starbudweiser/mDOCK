// mDOCK — réglages enregistrés (JSON dans Application Support). Un champ absent ou inconnu garde sa valeur par défaut.
import AppKit

enum ThemeChoice: String, Codable, CaseIterable { case light, dark, auto }

/// Façon d'ouvrir un dossier du Dock. `apple` : mDOCK laisse le Dock faire.
enum ViewKind: String, Codable, CaseIterable {
    case drawers, blocks, arc, grid, apple
    /// Vues par thème, proposées dans l'en-tête du panneau.
    static let themed: [ViewKind] = [.blocks, .drawers, .arc]
    var symbol: String { switch self { case .drawers: "sidebar.left"; case .blocks: "square.grid.2x2"; case .arc: "circle.grid.cross"; case .grid: "square.grid.3x3"; case .apple: "dock.rectangle" } }
}

struct Config: Codable, Equatable {
    static let textScales = [1.0, 1.15, 1.3, 1.5]
    var enabled = true
    var folders: [String: ViewKind] = [:]       // chemin du dossier → vue choisie ; absent : choix automatique
    var themeOf: [String: String] = [:]         // appli → thème corrigé à la main
    var notes: [String: String] = [:]           // appli → description écrite à la main
    var themeNames: [String: String] = [:]      // thème → nom choisi, thèmes ajoutés compris
    var themeOrder: [String] = []
    var effects = true
    var theme = ThemeChoice.auto
    var language = "auto"
    var legibleFont = false
    var textScale = 1.0
    var zoom = 1.0
    var autoUpdate = true
    var shortcut = ShortcutChoice.optCmdA    // panneau de toutes les applis
    var setupDone = false

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self), d = Config()
        func get<T: Decodable>(_ k: CodingKeys, _ d: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? d }
        enabled = get(.enabled, d.enabled)
        // Une vue inconnue (version plus récente) ne fait perdre que ce dossier-là.
        folders = get(.folders, [String: String]()).compactMapValues(ViewKind.init(rawValue:))
        themeOf = get(.themeOf, d.themeOf); notes = get(.notes, d.notes); themeNames = get(.themeNames, d.themeNames); themeOrder = get(.themeOrder, d.themeOrder)
        effects = get(.effects, d.effects); theme = get(.theme, d.theme); language = get(.language, d.language)
        legibleFont = get(.legibleFont, d.legibleFont); textScale = get(.textScale, d.textScale); zoom = get(.zoom, d.zoom)
        autoUpdate = get(.autoUpdate, d.autoUpdate); setupDone = get(.setupDone, d.setupDone)
        shortcut = get(.shortcut, d.shortcut)
        if !Config.textScales.contains(textScale) { textScale = 1 }
        if !zoom.isFinite || !(0.9...1.5).contains(zoom) { zoom = 1 }
    }

    static var folder: URL {
        if let forced = ProcessInfo.processInfo.environment["MDOCK_DATA"] { return URL(fileURLWithPath: forced) }
        let dev = (Bundle.main.bundleIdentifier ?? "").hasSuffix(".dev")
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(dev ? "mDOCK DEV" : "mDOCK")
    }
    static func load() -> Config { Store.read("config.json") ?? Config() }
    func save() { Store.write(self, "config.json") }
}

/// Lancements comptés par mDOCK (macOS remet les siens à zéro à chaque réinstallation) et dernière ouverture de chaque dossier.
struct Usage: Codable, Equatable {
    var launches: [String: Int] = [:]
    var seen: [String: Double] = [:]
    static func load() -> Usage { Store.read("usage.json") ?? Usage() }
    func save() { Store.write(self, "usage.json") }
}

enum Store {
    static func read<T: Decodable>(_ name: String) -> T? {
        guard let data = try? Data(contentsOf: Config.folder.appendingPathComponent(name)) else { return nil }
        if let v = try? JSONDecoder().decode(T.self, from: data) { return v }
        // Fichier illisible : gardé à côté avant de repartir des valeurs par défaut.
        try? data.write(to: Config.folder.appendingPathComponent("illisible-" + name))
        return nil
    }
    static func write<T: Encodable>(_ value: T, _ name: String) {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        do {
            try FileManager.default.createDirectory(at: Config.folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            let file = Config.folder.appendingPathComponent(name)
            try e.encode(value).write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        } catch { NSLog("mDOCK : \(name) non enregistré : \(error.localizedDescription)") }
    }
}
