import AppKit
import ServiceManagement
import SwiftUI
import Translation

// MARK: - Window

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    static let shared = SettingsWindowController()

    private var window: NSWindow?
    var isVisible: Bool { window?.isVisible ?? false }

    func show() {
        let window = self.window ?? makeWindow()
        AppActivation.windowOpened()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func windowWillClose(_ notification: Notification) {
        AppActivation.windowClosed()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 680),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = L10n.Settings.title
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: SettingsView())
        window.delegate = self
        window.center()
        self.window = window
        return window
    }
}

/// Slova lives in the menu bar; while one of its windows is open it gets a Dock icon and ⌘Tab.
@MainActor
enum AppActivation {
    static func windowOpened() { NSApp.setActivationPolicy(.regular) }

    static func windowClosed() {
        DispatchQueue.main.async {
            if !DictionaryWindowController.shared.isVisible && !SettingsWindowController.shared.isVisible {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}

// MARK: - View

struct SettingsView: View {
    @ObservedObject private var settings = AppSettings.shared
    @ObservedObject private var translator = TranslatorState.shared

    /// The interface language picked here; applied after a restart.
    @State private var interfaceChoice: String
    private let launchedWith: String
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var selectionAllowed = SelectionReader.isTrusted
    @State private var packStatus: LanguageAvailability.Status? = DocsRenderer.isRendering ? .installed : nil
    @State private var downloadConfig: TranslationSession.Configuration?

    init() {
        let current = AppSettings.shared.interfaceLanguageOverride ?? AppSettings.automatic
        _interfaceChoice = State(initialValue: current)
        launchedWith = current
    }

    /// The pair whose language pack matters most: the fixed word language (or the last one used) → target.
    private var mainPair: LanguagePair {
        let source = settings.sourceLanguage == AppSettings.automatic ? settings.lastSourceLanguage : settings.sourceLanguage
        return LanguagePair(source: source, target: settings.target(avoiding: source))
    }

    var body: some View {
        Form {
            Section {
                Picker(L10n.Settings.wordLanguage, selection: $settings.sourceLanguage) {
                    Label(L10n.Common.detectAutomatically, systemImage: "sparkles").tag(AppSettings.automatic)
                    Divider()
                    ForEach(translator.supportedLanguages, id: \.self) { Text(Languages.name($0)).tag($0) }
                }
                Picker(L10n.Settings.translateInto, selection: $settings.targetLanguage) {
                    ForEach(translator.supportedLanguages, id: \.self) { Text(Languages.name($0)).tag($0) }
                }
                LabeledContent(L10n.Settings.packs) {
                    HStack(spacing: 8) {
                        Text("\(Languages.name(mainPair.source)) → \(Languages.name(mainPair.target))")
                            .foregroundStyle(.secondary)
                        packBadge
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
                Picker(L10n.Settings.appearance, selection: $settings.appearance) {
                    ForEach(Appearance.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L10n.Settings.appLanguage, selection: $interfaceChoice) {
                    Text(L10n.Settings.appLanguageSystem(Languages.nativeName(systemInterfaceLanguage))).tag(AppSettings.automatic)
                    Divider()
                    ForEach(settings.interfaceLanguages, id: \.self) { Text(Languages.nativeName($0)).tag($0) }
                }
                .onChange(of: interfaceChoice) { _, choice in
                    settings.setInterfaceLanguage(choice == AppSettings.automatic ? nil : choice)
                }
                if interfaceChoice != launchedWith {
                    HStack {
                        Label(L10n.Settings.restartNeeded, systemImage: "arrow.clockwise.circle.fill")
                            .foregroundStyle(Palette.violet)
                        Spacer()
                        Button(L10n.Settings.restart) { settings.relaunch() }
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

    /// The language the system would pick for the interface (ignoring the override).
    private var systemInterfaceLanguage: String {
        let system = UserDefaults(suiteName: UserDefaults.globalDomain)?.stringArray(forKey: "AppleLanguages") ?? []
        return Bundle.preferredLocalizations(from: settings.interfaceLanguages, forPreferences: system).first ?? "en"
    }

    @ViewBuilder
    private var packBadge: some View {
        switch packStatus {
        case .installed:
            Label(L10n.Settings.packInstalled, systemImage: "checkmark.circle.fill").foregroundStyle(Palette.mint)
        case .supported:
            Button(L10n.Common.download) {
                if downloadConfig == nil { downloadConfig = mainPair.configuration } else { downloadConfig?.invalidate() }
            }
        case .unsupported:
            Label(L10n.Settings.packUnsupported, systemImage: "xmark.circle").foregroundStyle(.secondary)
        default:
            ProgressView().controlSize(.small)
        }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        let service = SMAppService.mainApp
        do {
            if on { try service.register() } else { try service.unregister() }
        } catch {
            launchAtLogin = service.status == .enabled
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
            ForEach(keys, id: \.self) { key in
                Text(key)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .frame(minWidth: 20)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.primary.opacity(0.07)))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(0.12)))
            }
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
