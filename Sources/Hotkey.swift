// mDOCK — raccourci clavier global du panneau de toutes les applis. Carbon : aucune autorisation demandée, rien ne tourne au repos.
import Carbon.HIToolbox
import Foundation

enum ShortcutChoice: String, Codable, CaseIterable {
    case optCmdA, ctrlOptSpace, f4, off
    var key: (code: Int, mods: Int)? {
        switch self { case .optCmdA: (Self.code(of: "a") ?? kVK_ANSI_A, optionKey | cmdKey); case .ctrlOptSpace: (kVK_Space, controlKey | optionKey); case .f4: (kVK_F4, 0); case .off: nil }
    }
    /// Position de la touche qui porte cette lettre sur le clavier en usage : en AZERTY, « a » est là où un clavier QWERTY a « q ».
    static func code(of letter: String) -> Int? {
        let sources = [TISCopyCurrentKeyboardLayoutInputSource(), TISCopyCurrentASCIICapableKeyboardLayoutInputSource()]
        for source in sources.compactMap({ $0?.takeRetainedValue() }) {
            guard let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { continue }
            let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
            let found = data.withUnsafeBytes { bytes -> Int? in
                guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
                for code in 0..<128 {
                    var dead: UInt32 = 0, length = 0, chars = [UniChar](repeating: 0, count: 4)
                    UCKeyTranslate(layout, UInt16(code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &length, &chars)
                    if String(utf16CodeUnits: chars, count: length).lowercased() == letter { return code }
                }
                return nil
            }
            if let found { return found }
        }
        return nil
    }
    var label: String {
        switch self { case .optCmdA: "⌥⌘A"; case .ctrlOptSpace: "⌃⌥" + L.t("key.space"); case .f4: "F4"; case .off: L.t("shortcut.none") }
    }
}

@MainActor
final class Hotkey {
    static let shared = Hotkey()
    private var ref: EventHotKeyRef?, handler: EventHandlerRef?, watching = false
    private(set) var registered: Int?       // position de la touche retenue (essais)

    func update() {
        if let ref { UnregisterEventHotKey(ref); self.ref = nil }
        let m = Model.shared
        m.shortcutTaken = false; registered = nil
        if !watching {      // clavier changé (AZERTY, QWERTY…) : la lettre change de place
            watching = true
            DistributedNotificationCenter.default().addObserver(forName: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil, queue: .main) { _ in MainActor.assumeIsolated { Hotkey.shared.update() } }
        }
        // L'édition de développement ne prend pas le raccourci à l'appli installée, sauf demande.
        if AppDelegate.isDev, ProcessInfo.processInfo.environment["MDOCK_HOTKEY"] == nil { return }
        guard m.config.enabled, let key = m.config.shortcut.key else { return }
        if handler == nil {
            var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in MainActor.assumeIsolated { Trace.log("raccourci reçu"); PanelController.shared.toggleAll() }; return noErr }, 1, &type, nil, &handler)
        }
        let status = RegisterEventHotKey(UInt32(key.code), UInt32(key.mods), EventHotKeyID(signature: 0x6D444B31, id: 1), GetApplicationEventTarget(), 0, &ref)
        if status == noErr { registered = key.code; Trace.log("raccourci posé sur la touche \(key.code)") } else { ref = nil; m.shortcutTaken = true; NSLog("mDOCK : raccourci \(m.config.shortcut.rawValue) refusé (\(status))") }
    }
}
