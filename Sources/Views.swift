// mDOCK — fenêtre : dossiers du Dock et leur vue, réglages en feuille, bulle d'accueil. Même charpente que mHAZE.
import AppKit
import SwiftUI

struct RootView: View {
    @ObservedObject var m = Model.shared
    var body: some View {
        VStack(spacing: 0) {
            band
            MainPage(m: m).frame(maxHeight: .infinity, alignment: .top).overlay { if m.showSettings { sheet } }
        }.foregroundStyle(C.text).font(ui(13)).background(C.bg).ignoresSafeArea(.container, edges: .top)
            .environment(\.locale, Locale(identifier: L.code))
    }
    private var band: some View {
        TitleBand(name: Brand.name).overlay(alignment: .trailing) {
            HStack(spacing: 10) {
                Text(L.t(m.config.enabled ? "state.on" : "state.off"))
                Switch(label: Brand.name, on: m.config.enabled) { m.config.enabled.toggle() }
                Button(L.t("settings")) { m.showSettings.toggle() }.buttonStyle(MatButton())
            }.padding(.trailing, 14)
        }
    }
    private var sheet: some View {
        ZStack(alignment: .top) {
            Socle.dynamic(dark: (0, 0, 0, 0.34), light: (0.169, 0.149, 0.098, 0.24)).onTapGesture { m.showSettings = false }
            SettingsSheet(m: m).frame(width: 560 * Sizes.text).padding(.top, 12)
        }
    }
}

struct MainPage: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(L.t("main.title")).font(ui(18, .bold)).foregroundStyle(C.textStrong).frame(minHeight: 25)
                    Text(L.t("main.sub")).font(ui(12)).foregroundStyle(C.textMuted).frame(minHeight: 17)
                }
                Spacer()
                if !m.config.folders.isEmpty { Button(L.t("main.reset")) { m.config.folders = [:] }.buttonStyle(MatButton()).help(L.t("main.resetHelp")) }
            }.padding(EdgeInsets(top: 12, leading: 16, bottom: 10, trailing: 16))
            VStack(spacing: 10) {
                if !m.trusted { access }
                if m.trusted && m.folders.isEmpty { Card { Text(L.t("main.empty")).foregroundStyle(C.textMuted).frame(maxWidth: .infinity, minHeight: 60) } }
                if !m.folders.isEmpty { columns }
                Text(L.t("main.hint")).font(ui(11.5)).foregroundStyle(C.textMuted).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 2)
            }.padding(.horizontal, 14).padding(.bottom, 14)
        }
    }
    private var access: some View {
        Card(grow: true) {
            VStack(spacing: 12) {
                Image(nsImage: Bundle.main.url(forResource: "AppIcon", withExtension: "icns").flatMap(NSImage.init(contentsOf:)) ?? NSApp.applicationIconImage).resizable().frame(width: Access.byHand ? 72 : 96, height: Access.byHand ? 72 : 96)
                Text(L.t("access.title")).font(ui(14, .bold)).foregroundStyle(C.textStrong)
                Text(L.t(m.partial ? "access.partial" : Access.byHand ? "access.why" : "access.text")).foregroundStyle(C.textMuted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                if Access.byHand { AccessSteps() }
                Button(L.t(Access.byHand ? "access.open" : "set.grant")) { m.askAccess() }.buttonStyle(MatButton(primary: true)).padding(.top, 4)
            }.frame(maxWidth: 520 * Sizes.text, maxHeight: .infinity).frame(maxWidth: .infinity)
        }
    }
    private var columns: some View {
        let half = (m.folders.count + 1) / 2
        return HStack(alignment: .top, spacing: 10) {
            ForEach([Array(m.folders.prefix(half)), Array(m.folders.dropFirst(half))].filter { !$0.isEmpty }, id: \.first!.path) { part in
                Card(h: 12, v: 4) { ForEach(part) { FolderLine(m: m, row: $0, last: $0.path == part.last?.path) } }
            }
        }
    }
}

/// Marche à suivre dans le volet de macOS 27.3, avec ses libellés exacts.
struct AccessSteps: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(Access.steps.enumerated()), id: \.offset) { i, step in
                HStack(alignment: .firstTextBaseline, spacing: 9) {
                    Text("\(i + 1)").font(ui(13, .bold)).foregroundStyle(C.textStrong).frame(width: 12 * Sizes.text, alignment: .trailing)
                    Text(step).fixedSize(horizontal: false, vertical: true)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FolderLine: View {
    @ObservedObject var m: Model
    let row: FolderRow, last: Bool
    var body: some View {
        let kind = m.kind(for: row)
        let menu = ceil(ViewKind.allCases.map { (L.t("view." + $0.rawValue) as NSString).size(withAttributes: [.font: Fonts.ns(13 * Sizes.text, .regular)]).width }.max() ?? 90) + 48
        HStack(spacing: 9) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: row.path)).resizable().frame(width: 24, height: 24)
            Text(row.name).foregroundStyle(C.textStrong).socleRowName(row.name)
            Text(row.apps == 0 ? L.t(row.isApps ? "count.nested" : "count.none") : row.apps == 1 ? L.t("apps.one") : L.t("apps", row.apps)).font(ui(11.5)).foregroundStyle(C.textMuted).lineLimit(1).fixedSize()
            Spacer(minLength: 4)
            Pick(label: row.name, items: ViewKind.allCases.map { ($0.rawValue, L.t("view." + $0.rawValue)) }, selected: kind.rawValue, width: menu) { m.config.folders[row.path] = ViewKind(rawValue: $0) }
        }.frame(minHeight: 36).overlay(alignment: .bottom) { if !last { Rectangle().fill(C.border).frame(height: 1) } }
    }
}

struct SettingsSheet: View {
    @ObservedObject var m: Model
    @ObservedObject var updates = UpdateEngine.shared
    private let names = ["fr": "Français", "en": "English", "es": "Español", "it": "Italiano"]
    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?" }

    var body: some View {
        VStack(spacing: 10) {
            HStack { Text(L.t("settings")).font(ui(17, .bold)).foregroundStyle(C.textStrong); Spacer(); Button(L.t("done")) { m.showSettings = false }.buttonStyle(MatButton()).keyboardShortcut(.cancelAction) }
            group {
                row(L.t("set.login")) { Switch(label: L.t("set.login"), on: m.atLogin) { m.setLogin(!m.atLogin) } }
                row(L.t("set.ax"), hint: L.t("set.axHint")) {
                    if m.trusted { Text(L.t("set.granted")).font(ui(13, .semibold)).foregroundStyle(C.success) } else { Button(L.t("set.grant")) { m.askAccess() }.buttonStyle(MatButton()) }
                }
                row(L.t("all.title"), hint: L.t(m.shortcutTaken ? "set.shortcutTaken" : "set.shortcutHint")) {
                    Pick(label: L.t("all.title"), items: ShortcutChoice.allCases.map { ($0.rawValue, $0.label) }, selected: m.config.shortcut.rawValue) { m.config.shortcut = ShortcutChoice(rawValue: $0) ?? .optCmdA }
                }
                row(L.t("set.effects"), hint: L.t("set.effectsHint"), last: true) { Switch(label: L.t("set.effects"), on: m.config.effects) { m.config.effects.toggle() } }
            }
            group {
                row(L.t("set.theme")) { Seg(items: ThemeChoice.allCases.map { ($0, L.t("look.\($0.rawValue)")) }, selected: m.config.theme, height: 22) { m.config.theme = $0 }.frame(width: 250 * Sizes.text) }
                row(L.t("set.language")) { Pick(label: L.t("set.language"), items: [("auto", L.t("set.langAuto"))] + L.codes.map { ($0, names[$0]!) }, selected: m.config.language) { m.config.language = $0 } }
                row(L.t("set.legible")) { Switch(label: L.t("set.legible"), on: m.config.legibleFont) { m.config.legibleFont.toggle() } }
                row(L.t("set.text")) { Seg(items: Sizes.texts.map { ($0, "\(Int(($0 * 100).rounded())) %") }, selected: m.config.textScale, height: 22) { m.config.textScale = $0 }.frame(width: 250 * Sizes.text) }
                row(L.t("set.zoom"), last: true) {
                    Pick(label: L.t("set.zoom"), items: InterfaceZoom.available(in: Sizes.area, base: Sizes.base).map { ("\($0)", InterfaceZoom.label($0)) }, selected: "\(m.shownZoom)") { m.config.zoom = Double($0) ?? 1 }
                }
            }
            group {
                row(L.t("set.auto")) { Switch(label: L.t("set.auto"), on: m.config.autoUpdate) { m.config.autoUpdate.toggle() } }
                row(L.t("set.version", version), last: true) { Button(L.t("set.check")) { updates.checkNow() }.buttonStyle(MatButton()).disabled(updates.isBusy).opacity(updates.isBusy ? 0.45 : 1) }
            }
        }.padding(.horizontal, 16).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(C.bg).shadow(color: .black.opacity(0.22), radius: 16, y: 12))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(C.border, lineWidth: 0.5))
    }
    private func group<V: View>(@ViewBuilder _ rows: () -> V) -> some View { Card(h: 14, v: 0) { rows() } }
    private func row<V: View>(_ label: String, hint: String? = nil, last: Bool = false, @ViewBuilder _ control: () -> V) -> some View {
        HStack(spacing: 8) {
            Text(label)
            if let hint { Text(hint).font(ui(11.5)).foregroundStyle(C.textMuted) }
            Spacer(minLength: 8)
            control()
        }.lineLimit(1).frame(minHeight: 34).overlay(alignment: .bottom) { if !last { Rectangle().fill(C.border).frame(height: 1) } }
    }
}

// MARK: Sous l'icône

struct Floating<V: View>: View {
    var width: CGFloat
    @ViewBuilder let content: V
    var body: some View {
        content.padding(16).frame(width: width * Sizes.text).foregroundStyle(C.text).font(ui(13))
            .background(C.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(C.border, lineWidth: 0.5))
    }
}

struct HelloBubble: View {
    @State var login = true
    var arrow: CGFloat = 0      // abscisse de la pointe depuis le centre de la bulle
    let done: (Bool) -> Void
    var body: some View {
        Floating(width: 320) {
            VStack(alignment: .leading, spacing: 0) {
                let ok = Model.shared.trusted, hand = !ok && Access.byHand
                Text(branded: L.t(hand ? "access.title" : "hello.title")).font(ui(15, .bold)).foregroundStyle(C.textStrong).fixedSize(horizontal: false, vertical: true)
                Text(L.t(ok ? "hello.text" : hand ? "access.why" : "hello.access")).foregroundStyle(C.textMuted).fixedSize(horizontal: false, vertical: true).padding(.top, 5).padding(.bottom, 12)
                if hand { AccessSteps().padding(.bottom, 12) }
                if !Model.shared.config.setupDone { HStack { Text(L.t("set.login")); Spacer(); Switch(label: L.t("set.login"), on: login) { login.toggle() } }.frame(minHeight: 28).padding(.bottom, 12) }
                Button(L.t(ok ? "hello.ok" : hand ? "access.open" : "set.grant")) { done(login) }.buttonStyle(MatButton(primary: true, wide: true)).keyboardShortcut(.defaultAction)
            }
        }.padding(.top, 6).background(alignment: .top) { Rectangle().fill(C.surfaceRaised).frame(width: 12, height: 12).rotationEffect(.degrees(45)).offset(x: arrow, y: 1) }
    }
}
