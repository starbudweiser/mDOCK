// mDOCK — thèmes d'applis : liste, rangement proposé, corrections. Logique pure, essayée par `--selftest`.
import Foundation

struct AppTheme: Equatable { let id: String; let name: String; let short: String; let symbol: String }

enum Themes {
    /// Ordre de départ ; `other` ferme toujours la marche.
    static let builtIn: [(id: String, symbol: String)] = [
        ("video", "film"), ("image", "photo"), ("text", "doc.text"), ("desk", "macwindow.on.rectangle"), ("chat", "bubble.left.and.bubble.right"),
        ("care", "sparkles"), ("life", "house"), ("file", "folder"), ("code", "terminal"), ("game", "gamecontroller"), ("sound", "waveform"),
        ("web", "globe"), ("tool", "wrench.and.screwdriver"), ("other", "square.dashed"),
    ]
    static let ids = builtIn.map(\.id)

    static func make(_ id: String, _ c: Config) -> AppTheme {
        let custom = c.themeNames[id]
        guard let b = builtIn.first(where: { $0.id == id }) else { return AppTheme(id: id, name: custom ?? id, short: custom ?? id, symbol: "tag") }
        return AppTheme(id: id, name: custom ?? L.t("theme." + id), short: custom ?? L.t("short." + id), symbol: b.symbol)
    }
    /// Tous les thèmes dans l'ordre choisi : ceux de l'utilisateur, puis ceux qu'il n'a pas déplacés, puis « Autres ».
    static func ordered(_ c: Config) -> [String] {
        let known = Set(ids).union(c.themeNames.keys)
        var out = c.themeOrder.filter { known.contains($0) && $0 != "other" }
        for id in ids + c.themeNames.keys.sorted() where id != "other" && !out.contains(id) { out.append(id) }
        return out + ["other"]
    }

    private static let categories: [String: String] = [
        "video": "video", "photography": "image", "graphics-design": "image", "music": "sound", "productivity": "text", "business": "text", "education": "text",
        "reference": "text", "books": "text", "developer-tools": "code", "social-networking": "chat", "utilities": "tool", "entertainment": "life", "lifestyle": "life",
        "news": "life", "travel": "life", "weather": "life", "finance": "life", "sports": "life", "health-fitness": "life", "medical": "life", "food-and-drink": "life", "shopping": "life",
    ]
    /// Thème proposé : appli connue, navigateur, catégorie annoncée par l'appli, puis types de documents qu'elle ouvre.
    static func guess(known: String?, category: String?, documents: Set<String>, schemes: Set<String>) -> String {
        if let known { return known }
        if schemes.contains("https") || schemes.contains("http") { return "web" }
        if let c = category?.replacingOccurrences(of: "public.app-category.", with: "") {
            if c.hasSuffix("games") { return "game" }
            if let t = categories[c] { return t }
        }
        func any(_ prefixes: String...) -> Bool { documents.contains { d in prefixes.contains { d.hasPrefix($0) } } }
        if schemes.contains("mailto") || schemes.contains("tel") { return "chat" }
        if any("public.movie", "public.mpeg", "com.apple.quicktime", "public.avi") { return "video" }
        if any("public.audio", "public.mp3", "com.microsoft.waveform") { return "sound" }
        if any("public.image", "public.png", "public.jpeg", "com.adobe.photoshop", "com.adobe.illustrator") { return "image" }
        if any("public.source-code", "public.shell-script") { return "code" }
        if any("public.zip-archive", "public.archive", "public.disk-image") { return "file" }
        if any("com.adobe.pdf", "public.text", "public.plain-text", "public.rtf", "org.openxmlformats", "com.microsoft.word") { return "text" }
        return "other"
    }

    /// Applis que ni la liste connue ni leur catégorie ne rangent bien : reconnues à leur nom de fichier.
    private static let names: [(String, String)] = [
        ("video", "After Effects|Premiere|Media Encoder|DaVinci|Fusion|Blackmagic RAW|Proxy Generator|Compressor|BetterStabilizer|VideoDenoise|Blackmagic Remote|OBS|IINA|VLC|LUMIX|HyperFrames|b\\.tv|Camo|Bezel|Plex|Prime Video|^TV$|QuickTime|SplitScreen|Google Flow|AirServer"),
        ("image", "Photoshop|Illustrator|InDesign|Lightroom|Bridge|Dimension|Substance|Character Animator|Animate|DNG|Blender|Cinema 4D|Maxon|Layout|Modeler|Blockbench|Silo|FBX|Meshy|Photo|HeliconFocus|Zerene|Photomatix|Image|Meta[Ii]mage|OmniGraffle|Fonts?|PopChar|FontDoctor|Color|Paletton|Pixel|Freeform|Preview|Avatar|Aspect Ratio|Name[Tt]hat|SkyORB|set\\.a\\.light|Godox|Broidery|OverPicture|Un\\.tablo|Spell Book"),
        ("sound", "Audition|Fairlight|iZotope|RX 1|Neural Mix|SomaFM|Swinsian|Music|Podcasts|myTuner|VoiceMemos|MacWhisper|SpeakMe"),
        ("code", "Xcode|Visual Studio|CotEditor|iTerm|^Terminal|Python|Py Editor|IDLE|Hopper|Claude|Gemini|Antigravity|Script Editor|Developer|Poedit|PlistEdit|Grapher|Userscripts|Tampermonkey|Unity"),
        ("chat", "Discord|Signal|Telegram|Teams|Mail|Messages|FaceTime|^Phone|Contacts"),
        ("text", "Pages|Numbers|Keynote|Notion|Notes|TextEdit|Acrobat|PdfCraft|Stickies|Google Docs|Google Sheets|Google Slides|Dictionary|Books|Journal|Innvoice"),
        ("web", "Safari|Brave|Transmit|VNC|Remote Desktop|Speedtest|Wayback|Google Cloud|Screen Sharing|NZBVortex"),
        ("game", "Chess|Steam|Games|Mania|Trackmania|TmForever|Oblivion|GTA|CrossOver"),
        ("life", "Calendar|Reminders|Clock|Maps|Home|Weather|News|Stocks|FindMy|Family Link|LCL|eBay|Amazon|Pronote|TwoNav|Ventusky|^Land$|Tips"),
        ("file", "Burn|balenaEtcher|macUSB|USBclean|Disk Utility|Archive|Name Mangler|Time Machine|Stellar|Parcel|Mist|BatChmod|Chmod|Migration|Drop"),
        ("tool", "Amphetamine|Activity Monitor|Console|System|App Store|Apps|Automator|Calculator|Siri|Shortcuts|Passwords|AirPort|Bluetooth|ColorSync|Magnifier|Print|Screenshot|VoiceOver|Digital Color|Mission|iPhone Mirroring|Control Center|Loupedeck|logioptions|HotKey|Key Codes|Gas Mask|PrefEdit|Short Menu|SFMenuBar|Black Out|Apple Configurator|AJA|Disk Speed|Exporter|mot de passe|Creative Cloud|FxFactory|aescripts|Mister Horse"),
    ]
    static func byName(_ name: String) -> String? { names.first { name.range(of: $0.1, options: .regularExpression) != nil }?.0 }

    /// Range les blocs en rangées pleines de `columns` colonnes ; les cases en trop vont au dernier bloc de la rangée.
    static func pack(_ counts: [Int], columns: Int) -> [[(index: Int, span: Int)]] {
        var rest = counts.enumerated().map { (index: $0.offset, span: min(columns, max(2, ($0.element + 1) / 2))) }, out: [[(index: Int, span: Int)]] = []
        while let first = rest.first {
            let others = Array(rest.dropFirst())
            var best = [first], bestSum = first.span
            func search(_ from: Int, _ taken: [(index: Int, span: Int)], _ sum: Int) {
                if sum > bestSum { best = taken; bestSum = sum }
                guard bestSum < columns else { return }
                for j in from..<max(from, others.count) where sum + others[j].span <= columns {
                    search(j + 1, taken + [others[j]], sum + others[j].span)
                    if bestSum == columns { return }
                }
            }
            search(0, [first], first.span)
            best[best.count - 1].span += columns - bestSum
            out.append(best)
            rest.removeAll { r in best.contains { $0.index == r.index } }
        }
        return out
    }
}
