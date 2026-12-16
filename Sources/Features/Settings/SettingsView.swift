import AppKit
import SwiftUI
import Core
import Platform
import UI
import Translation

/// The Settings window: languages, appearance, general options, shortcuts.
public struct SettingsView: View {
    @Environment(WordStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @Environment(TranslationService.self) private var translator
    @Environment(InterfaceLanguage.self) private var interfaceLanguage

    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var selectionAllowed = SelectionReader.isTrusted
    @State private var packStatus: LanguageAvailability.Status?
    @State private var downloadConfig: TranslationSession.Configuration?

    public init() {}

    public var body: some View {
        @Bindable var preferences = preferences
        let mainPair = preferences.mainPair(store: store)

        Form {
            Section {
                Picker(L10n.Settings.wordLanguage, selection: $preferences.sourceLanguage) {
                    Label(L10n.Common.detectAutomatically, systemImage: "sparkles").tag(Preferences.automatic)
                    Divider()
                    ForEach(translator.supportedLanguages, id: \.self) { Text(Languages.name($0)).tag($0) }
                }
                Picker(L10n.Settings.translateInto, selection: $preferences.targetLanguage) {
                    ForEach(translator.supportedLanguages, id: \.self) { Text(Languages.name($0)).tag($0) }
                }
                LabeledContent(L10n.Settings.packs) {
                    HStack(spacing: 8) {
                        Text("\(Languages.name(mainPair.source)) → \(Languages.name(mainPair.target))")
                            .foregroundStyle(.secondary)
                        packBadge(for: mainPair)
                    }
                }
            } header: {
                Label(L10n.Settings.sectionLanguages, systemImage: "character.bubble")
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.Settings.wordLanguageFooter)
                        .foregroundStyle(.secondary)
                    Button(L10n.Settings.packsManage) {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Localization-Settings.extension")!)
                    }
                    .buttonStyle(.link)
                }
                .font(.system(size: 11))
                .footerAlignment()
            }

            Section {
                Picker(L10n.Settings.appearance, selection: $preferences.appearance) {
                    ForEach(Appearance.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L10n.Settings.appLanguage, selection: interfaceChoice) {
                    Text(L10n.Settings.appLanguageSystem(Languages.nativeName(interfaceLanguage.systemLanguage)))
                        .tag(Preferences.automatic)
                    Divider()
                    ForEach(interfaceLanguage.available, id: \.self) { Text(Languages.nativeName($0)).tag($0) }
                }
                if interfaceLanguage.needsRelaunch {
                    HStack {
                        Label(L10n.Settings.restartNeeded, systemImage: "arrow.clockwise.circle.fill")
                            .foregroundStyle(Palette.violet)
                        Spacer()
                        Button(L10n.Settings.restart) { interfaceLanguage.relaunch() }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
            } header: {
                Label(L10n.Settings.sectionInterface, systemImage: "globe")
            } footer: {
                Text(L10n.Settings.appLanguageFooter)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .footerAlignment()
            }

            Section {
                Toggle(L10n.Settings.launchAtLogin, isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in setLaunchAtLogin(on) }
                LabeledContent(L10n.Settings.selection) {
                    if selectionAllowed {
                        Label(L10n.Settings.selectionGranted, systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Palette.mint)
                    } else {
                        Button(L10n.Settings.selectionGrant) {
                            if !SelectionReader.requestPermission() { SelectionReader.openAccessibilitySettings() }
                        }
                    }
                }
            } header: {
                Label(L10n.Settings.sectionGeneral, systemImage: "gearshape")
            }

            Section {
                LabeledContent(L10n.Settings.shortcutAdd) { ShortcutKeys(keys: ["⌃", "⌥", "W"]) }
                LabeledContent(L10n.Settings.shortcutOpen) { ShortcutKeys(keys: ["⌃", "⌥", "D"]) }
                LabeledContent(L10n.Settings.shortcutQuiz) { ShortcutKeys(keys: ["⌃", "⌥", "Q"]) }
            } header: {
                Label(L10n.Settings.sectionShortcuts, systemImage: "keyboard")
            }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .frame(minHeight: 640)
        .task(id: mainPair) { packStatus = await translator.status(for: mainPair, refresh: true) }
        .task { await translator.loadSupportedLanguages() }
        .translationTask(downloadConfig) { session in
            do { try await session.prepareTranslation() } catch { NSLog("Slova: \(error)") }
            packStatus = await translator.status(for: mainPair, refresh: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            selectionAllowed = SelectionReader.isTrusted
        }
    }

    /// The interface-language picker: `automatic` or a language code.
    private var interfaceChoice: Binding<String> {
        Binding(get: { interfaceLanguage.override ?? Preferences.automatic },
                set: { interfaceLanguage.set($0 == Preferences.automatic ? nil : $0) })
    }

    @ViewBuilder
    private func packBadge(for pair: LanguagePair) -> some View {
        switch packStatus ?? translator.knownStatus(for: pair) {
        case .installed:
            Label(L10n.Settings.packInstalled, systemImage: "checkmark.circle.fill").foregroundStyle(Palette.mint)
        case .supported:
            Button(L10n.Common.download) {
                if downloadConfig == nil { downloadConfig = pair.configuration } else { downloadConfig?.invalidate() }
            }
        case .unsupported:
            Label(L10n.Settings.packUnsupported, systemImage: "xmark.circle").foregroundStyle(.secondary)
        default:
            ProgressView().controlSize(.small)
        }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        guard on != LoginItem.isEnabled else { return }
        do {
            try LoginItem.setEnabled(on)
        } catch {
            launchAtLogin = LoginItem.isEnabled
            let alert = NSAlert()
            alert.messageText = L10n.Settings.loginFailed
            alert.informativeText = error.localizedDescription + "\n\n" + L10n.Settings.loginFailedTip
            alert.runModal()
        }
    }
}

private struct ShortcutKeys: View {
    var keys: [String]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(keys, id: \.self) { KeyCap($0) }
        }
    }
}

private extension View {
    /// Grouped-form footers are trailing-aligned by default; keep them flush left.
    func footerAlignment() -> some View {
        multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
