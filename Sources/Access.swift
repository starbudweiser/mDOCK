// mDOCK — autorisation de lire le Dock et de répondre au clic.
// Depuis macOS 27.3, elle n'est plus dans « Accessibilité » mais dans « Ignorer les protections du système et des apps » :
// macOS n'affiche plus de demande, l'utilisateur ajoute l'appli lui-même avec « + ». Un accès limité à certaines apps
// rend `AXIsProcessTrusted` vrai sans qu'aucun clic n'arrive : seul l'accès à toutes les apps compte.
import AppKit
import ApplicationServices

enum Access {
    enum State { case none, partial, full }

    /// Nouveau volet (macOS 27.3 et plus). MDOCK_ACCESS=old montre les textes d'avant dans les captures.
    static var byHand: Bool {
        if ProcessInfo.processInfo.environment["MDOCK_ACCESS"] == "old" { return false }
        if #available(macOS 27.3, *) { return true }
        return false
    }
    static var state: State {
        guard AXIsProcessTrusted() else { return .none }
        if #available(macOS 27.3, *) {
            return AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionTargetBundleIdentifier: kAXTrustedCheckTargetAllApplications] as CFDictionary) ? .full : .partial
        }
        return .full
    }

    /// Avant 27.3, macOS affiche sa demande. Ensuite, la demande inscrit seulement mDOCK sous « + » : on ouvre donc le volet.
    static func request() {
        if #available(macOS 27.3, *) {
            _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true, kAXTrustedCheckOptionTargetBundleIdentifier: kAXTrustedCheckTargetAllApplications] as CFDictionary)
            NSWorkspace.shared.open(pane)
        } else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        }
    }
    static let pane = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Accessibility")!

    /// Libellés de macOS, dans la langue du Mac (pas celle choisie pour mDOCK) : ils doivent se lire tels quels à l'écran.
    static let labels: [String: [String]] = [   // clé du volet : [fr, en, es, it]
        "ACCESSIBILITY_ADD_MENU_RECENTLY_REQUESTED": ["Demande récente", "Recently Requested", "Solicitudes recientes", "Richieste recenti"],
        "ACCESSIBILITY_ADD_BYPASS": ["Ignorer les protections système", "Override System Protections", "Anular protecciones del sistema", "Ignora protezioni di sistema"],
        "ACCESSIBILITY_BYPASS_ALLOW": ["Permettre d'ignorer les protections du système et des apps", "Allow System & App Protection Override", "Permitir anular las protecciones del sistema y las apps", "Consenti di ignorare le protezioni di sistema e app"],
    ]
    static func label(_ key: String) -> String {
        let mac = String((Locale.preferredLanguages.first ?? "en").prefix(2)), i = L.codes.firstIndex(of: ProcessInfo.processInfo.environment["MDOCK_LANG"] ?? mac) ?? 1
        return labels[key]![i]
    }
    static var steps: [String] {
        [L.t("access.step1", label("ACCESSIBILITY_ADD_MENU_RECENTLY_REQUESTED")), L.t("access.step2", label("ACCESSIBILITY_ADD_BYPASS")),
         L.t("access.step3", label("ACCESSIBILITY_BYPASS_ALLOW")), L.t("access.step4")]
    }

    /// Libellés qui ne sont plus ceux de ce Mac (essais) : le volet a été renommé.
    static func renamed() -> [String] {
        let file = "/System/Library/ExtensionKit/Extensions/SecurityPrivacyExtension.appex/Contents/Resources/Localizable.loctable"
        guard byHand, let d = FileManager.default.contents(atPath: file), let t = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any] else { return [] }
        return labels.flatMap { key, row in zip(L.codes, row).compactMap { code, ours in
            ((t[code] as? [String: Any])?[key] as? String)?.replacingOccurrences(of: "’", with: "'") == ours ? nil : "\(key) \(code)"
        } }.sorted()
    }
}
