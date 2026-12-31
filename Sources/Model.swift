// mDOCK — état partagé : réglages, lancements comptés, dossiers du Dock, applis ouvertes.
import AppKit
import ServiceManagement
import SwiftUI

enum Brand {
    static let name = "mDOCK"
    static let color = Socle.dynamic(dark: (0.596, 0.847, 0.890, 1), light: (0.086, 0.376, 0.431, 1))
}

struct FolderRow: Identifiable, Equatable {
    let name: String, path: String, apps: Int, isApps: Bool
    var id: String { path }
    static func read(_ f: DockFolder) -> FolderRow {
        let s = Catalog.isGuarded(f.path) ? (apps: 0, isApps: false) : Catalog.survey(f.path)
        return FolderRow(name: f.name, path: f.path, apps: s.apps, isApps: s.isApps)
    }
}

@MainActor
final class Model: ObservableObject {
    static let shared = Model()
    @Published var config = Config() { didSet { if config != oldValue { changed(oldValue) } } }
    @Published var showSettings = false { didSet { if showSettings != oldValue, !preview { DispatchQueue.main.async { AppDelegate.shared?.fit() } } } }
    @Published var trusted = false { didSet { if trusted != oldValue, !preview { DispatchQueue.main.async { AppDelegate.shared?.fit(); Presence.shared.accessChanged() } } } }
    @Published var partial = false              // macOS 27.3 : accès donné à certaines apps seulement
    @Published var atLogin = false
    @Published var shortcutTaken = false        // le raccourci choisi est refusé par macOS
    @Published var shownZoom = 1.0
    @Published private(set) var folders: [FolderRow] = [] { didSet { if !preview { DispatchQueue.main.async { AppDelegate.shared?.fit() } } } }
    var usage = Usage()
    var lastTheme: [String: String] = [:]       // dernier tiroir ouvert, le temps de la session
    var preview = false                         // captures et essais : aucun effet sur le système
    private static let icons = DispatchQueue(label: "mDOCK icônes", qos: .utility)     // une icône à la fois, sans presser
    private var asking: Timer?
    private var saving: DispatchWorkItem?, savingUsage: DispatchWorkItem?

    var isDark: Bool { config.theme == .dark || config.theme == .auto && UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark" }
    /// Identifiants des applis ouvertes, lus à chaque ouverture du panneau.
    var running: Set<String> { Set(NSWorkspace.shared.runningApplications.compactMap { $0.isTerminated ? nil : $0.bundleIdentifier }) }

    func kind(for f: FolderRow) -> ViewKind { config.folders[f.path] ?? Catalog.automatic(apps: f.apps, isApps: f.isApps) }

    private func changed(_ old: Config) {
        L.force(config.language); Fonts.apply(config.legibleFont)
        guard !preview else { return }
        saving?.cancel()
        let w = DispatchWorkItem { MainActor.assumeIsolated { Model.shared.config.save() } }
        saving = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
        if old.theme != config.theme { applyTheme() }
        if old.language != config.language { AppDelegate.shared?.languageChanged() }
        if old.enabled != config.enabled { Presence.shared.update(); watch() }
        if old.folders != config.folders { tellWatcher() }
        if old.enabled != config.enabled || old.shortcut != config.shortcut { Hotkey.shared.update() }
        if old.textScale != config.textScale || old.zoom != config.zoom || old.legibleFont != config.legibleFont || old.language != config.language {
            DispatchQueue.main.async { AppDelegate.shared?.applySize() }
        }
    }
    /// Une appli vient de s'ouvrir, par mDOCK ou autrement.
    func noteLaunch(_ id: String) { usage.launches[id, default: 0] += 1; saveUsage() }
    func saveNow() { saving?.cancel(); savingUsage?.cancel(); if !preview { config.save(); usage.save() } }
    func saveUsage() {
        guard !preview else { return }
        savingUsage?.cancel()
        let w = DispatchWorkItem { MainActor.assumeIsolated { Model.shared.usage.save() } }
        savingUsage = w; DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: w)
    }

    /// Relit les dossiers posés dans le Dock (au démarrage, à l'ouverture de la fenêtre, et quand le Dock change).
    func readDock() {
        guard trusted, !preview else { return }
        DispatchQueue.global(qos: .utility).async {
            let rows = DockAX.folders().map(FolderRow.read)
            DispatchQueue.main.async { MainActor.assumeIsolated { let m = Model.shared; if m.folders != rows { m.folders = rows }; m.tellWatcher(); m.warm() } }
        }
    }
    func setFolders(_ rows: [FolderRow]) { folders = rows }
    private func tellWatcher() { DockWatcher.shared.update(Dictionary(folders.map { ($0.path, kind(for: $0) != .apple) }, uniquingKeysWith: { a, _ in a })) }
    /// Prépare les icônes des dossiers à tiroirs, en tâche de fond : la première ouverture est aussi rapide que les suivantes.
    private func warm() {
        let c = config, paths = folders.filter { kind(for: $0) != .apple && $0.apps > 0 }.map(\.path), scales = Set(NSScreen.screens.map(\.backingScaleFactor)), z = CGFloat(c.zoom)
        let kinds = Dictionary(folders.map { ($0.path, kind(for: $0)) }, uniquingKeysWith: { a, _ in a })
        for p in paths { for i in Catalog.shared.items(in: p, c) { Self.icons.async {
            // Les trois vues à thèmes sont prêtes d'avance : changer de vue n'attend pas les icônes.
            let sizes: [CGFloat] = switch kinds[p] { case .drawers, .blocks, .arc: [28, 40, 42]; default: [52] }
            for s in scales { for size in sizes { _ = Icons.shared.image(i.path, points: (size * z).rounded(), scale: s, stamp: i.changed) } }
        } } }
    }

    /// Lit toutes les applis et prépare leurs icônes en tâche de fond : le premier appel du raccourci répond aussitôt.
    func warmAll() {
        guard config.enabled, config.shortcut != .off else { return }
        let z = CGFloat(config.zoom), scales = Set(NSScreen.screens.map(\.backingScaleFactor))
        for i in Catalog.shared.allApps(config) { Self.icons.async { for s in scales { _ = Icons.shared.image(i.path, points: (52 * z).rounded(), scale: s, stamp: i.changed) } } }
    }

    /// Met l'écoute du Dock en accord avec le réglage et l'autorisation.
    func watch() {
        guard !preview else { return }
        let s = Access.state; trusted = s == .full; partial = s == .partial
        if config.enabled && trusted { if DockWatcher.shared.start() { readDock() } } else { DockWatcher.shared.stop(); PanelController.shared.close() }
    }

    func applyTheme() { Socle.apply(config.theme == .light ? .light : config.theme == .dark ? .dark : .system) }
    func refreshSystem() {
        let s = Access.state, now = s == .full
        if partial != (s == .partial) { partial = s == .partial; DispatchQueue.main.async { AppDelegate.shared?.fit() } }
        if now != trusted || (now && config.enabled && !DockWatcher.shared.isRunning) { watch() } else if now { readDock() }
        trusted = now; atLogin = SMAppService.mainApp.status == .enabled
    }
    func setLogin(_ on: Bool) {
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } } catch {
            NSLog("mDOCK : ouverture au démarrage : \(error.localizedDescription)")
            SMAppService.openSystemSettingsLoginItems()
        }
        atLogin = SMAppService.mainApp.status == .enabled
    }
    /// Demande l'autorisation, puis la guette toutes les deux secondes pendant dix minutes au plus : macOS 27.3 ne prévient pas toujours.
    func askAccess() {
        if Access.byHand { showSettings = false }       // la marche à suivre est dans la page principale
        Access.request()
        asking?.invalidate(); var left = 300
        asking = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { t in MainActor.assumeIsolated {
            left -= 1; Model.shared.refreshSystem()
            if Model.shared.trusted || left == 0 { t.invalidate() }
        } }
    }
    func zoom(_ step: Int) { config.zoom = InterfaceZoom.next(from: shownZoom, step: step, in: InterfaceZoom.available(in: Sizes.area, base: Sizes.base)) }
}
