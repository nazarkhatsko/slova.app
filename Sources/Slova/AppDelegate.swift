import AppKit
import Carbon.HIToolbox
import Core
import Platform
import UI

/// Wires the app together: menus, hotkeys, the Services item and the windows.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, AppCommands {
    private let app: AppEnvironment
    private let router: WindowRouter
    private var statusMenu: StatusMenuController?
    private lazy var serviceProvider = ServiceProvider { [weak self] in self?.router.showQuickAdd(prefill: $0) }
    private var lastPasteboardChange = NSPasteboard.general.changeCount

    init(app: AppEnvironment) {
        self.app = app
        router = WindowRouter(app: app)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        followAppearance()
        NSApp.mainMenu = MainMenu.make(commands: self)
        statusMenu = StatusMenuController(store: app.store, commands: self)

        // Context menu: right-click on selected text → "Add to Slova Dictionary"
        NSApp.servicesProvider = serviceProvider
        NSUpdateDynamicServices()

        HotKeyCenter.shared.register(.controlOption(kVK_ANSI_W)) { [weak self] in self?.quickAddFromSelection() }
        HotKeyCenter.shared.register(.controlOption(kVK_ANSI_D)) { [weak self] in self?.openDictionary() }
        HotKeyCenter.shared.register(.controlOption(kVK_ANSI_Q)) { [weak self] in self?.openQuiz() }

        Task { await app.translator.loadSupportedLanguages() }

        if !app.preferences.didOnboard {
            app.preferences.didOnboard = true
            router.showDictionary()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        router.showDictionary()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: Commands

    /// ⌃⌥W: takes the word currently selected in the frontmost app.
    func quickAddFromSelection() {
        guard SelectionReader.isTrusted else {
            // Ask for the permission once; until it is granted, fall back to the clipboard.
            if !app.preferences.askedAccessibility {
                app.preferences.askedAccessibility = true
                SelectionReader.requestPermission()
            }
            quickAdd()
            return
        }
        Task {
            let selected = await SelectionReader.selectedText().flatMap(TextCleaner.clean)
            lastPasteboardChange = NSPasteboard.general.changeCount
            if let selected { router.showQuickAdd(prefill: selected) } else { quickAdd() }
        }
    }

    /// Opens the panel; a word copied just before (⌘C) is filled in.
    @objc func quickAdd() {
        let pb = NSPasteboard.general
        var prefill: String?
        if pb.changeCount != lastPasteboardChange, let s = pb.string(forType: .string) {
            prefill = TextCleaner.looksLikeWord(s)
        }
        lastPasteboardChange = pb.changeCount
        router.showQuickAdd(prefill: prefill)
    }

    @objc func openDictionary() { router.showDictionary() }

    @objc func openQuiz() { router.showQuiz() }

    @objc func openSettings() { router.showSettings() }

    @objc func setupSelectionAccess() {
        if !SelectionReader.requestPermission() { SelectionReader.openAccessibilitySettings() }
    }

    // MARK: Appearance

    /// Applies the theme from Settings now and whenever it changes.
    private func followAppearance() {
        withObservationTracking {
            NSApp.appearance = app.preferences.appearance.nsAppearance
        } onChange: {
            Task { @MainActor [weak self] in self?.followAppearance() }
        }
    }
}

/// The "Add to Slova Dictionary" context-menu item (macOS Services).
final class ServiceProvider: NSObject {
    private let onWord: @MainActor (String) -> Void

    init(onWord: @escaping @MainActor (String) -> Void) {
        self.onWord = onWord
    }

    @objc func addWord(_ pboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let raw = pboard.string(forType: .string), let text = TextCleaner.clean(raw) else {
            error.pointee = L10n.Service.noSelection as NSString
            return
        }
        DispatchQueue.main.async { [onWord] in
            MainActor.assumeIsolated { onWord(text) }
        }
    }
}
