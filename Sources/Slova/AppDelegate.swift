import AppKit
import Carbon.HIToolbox

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let serviceProvider = ServiceProvider()
    private var lastPasteboardChange = NSPasteboard.general.changeCount

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppSettings.shared.applyAppearance()
        buildMainMenu()
        buildStatusItem()

        // Context menu: right-click on selected text → "Add to Slova Dictionary"
        NSApp.servicesProvider = serviceProvider
        NSUpdateDynamicServices()

        // ⌃⌥W — add a word, ⌃⌥D — open the dictionary
        let mods = controlKey | optionKey
        HotKeyCenter.shared.register(keyCode: kVK_ANSI_W, modifiers: mods) { [weak self] in self?.quickAddFromSelection() }
        HotKeyCenter.shared.register(keyCode: kVK_ANSI_D, modifiers: mods) { DictionaryWindowController.shared.show() }

        Task { await TranslatorState.shared.loadSupportedLanguages() }

        if !UserDefaults.standard.bool(forKey: "didOnboard") {
            UserDefaults.standard.set(true, forKey: "didOnboard")
            DictionaryWindowController.shared.show()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        DictionaryWindowController.shared.show()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: Actions

    /// Hotkey handler: takes the word currently selected in the frontmost app.
    func quickAddFromSelection() {
        guard SelectionReader.isTrusted else {
            // Ask for the permission once; until it is granted, fall back to the clipboard.
            if !UserDefaults.standard.bool(forKey: "askedAccessibility") {
                UserDefaults.standard.set(true, forKey: "askedAccessibility")
                SelectionReader.requestPermission()
            }
            quickAdd()
            return
        }
        Task { @MainActor in
            let selected = await SelectionReader.selectedText().flatMap(TextCleaner.clean)
            lastPasteboardChange = NSPasteboard.general.changeCount
            if let selected {
                QuickAddController.shared.show(prefill: selected)
            } else {
                quickAdd()
            }
        }
    }

    @objc func quickAdd() {
        // If a word was just copied (⌘C), prefill it.
        let pb = NSPasteboard.general
        var prefill: String?
        if pb.changeCount != lastPasteboardChange, let s = pb.string(forType: .string) {
            prefill = TextCleaner.looksLikeWord(s)
        }
        lastPasteboardChange = pb.changeCount
        QuickAddController.shared.show(prefill: prefill)
    }

    @objc func setupSelectionAccess() {
        if !SelectionReader.requestPermission() { SelectionReader.openAccessibilitySettings() }
    }

    @objc func openDictionary() { DictionaryWindowController.shared.show() }

    @objc func openSettings() { SettingsWindowController.shared.show() }

    // MARK: Menus

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "character.book.closed.fill", accessibilityDescription: "Slova")
            image?.isTemplate = true
            button.image = image
            button.toolTip = L10n.Menu.tooltip
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu == statusItem.menu else { return }
        menu.removeAllItems()

        let add = NSMenuItem(title: L10n.Menu.addWord, action: #selector(quickAdd), keyEquivalent: "w")
        add.keyEquivalentModifierMask = [.control, .option]
        add.image = NSImage(systemSymbolName: "plus.circle", accessibilityDescription: nil)
        add.target = self
        menu.addItem(add)

        let open = NSMenuItem(title: L10n.Menu.openDictionary, action: #selector(openDictionary), keyEquivalent: "d")
        open.keyEquivalentModifierMask = [.control, .option]
        open.image = NSImage(systemSymbolName: "book", accessibilityDescription: nil)
        open.target = self
        menu.addItem(open)

        menu.addItem(.separator())

        let store = WordStore.shared
        let stats = NSMenuItem(
            title: L10n.Menu.stats(learned: store.learnedCount, total: store.words.count, toLearn: store.toLearnCount),
            action: nil, keyEquivalent: "")
        stats.isEnabled = false
        menu.addItem(stats)

        menu.addItem(.separator())

        if SelectionReader.isTrusted {
            let ok = NSMenuItem(title: L10n.Menu.selectionReady, action: nil, keyEquivalent: "")
            ok.isEnabled = false
            menu.addItem(ok)
        } else {
            let access = NSMenuItem(title: L10n.Menu.allowSelection, action: #selector(setupSelectionAccess), keyEquivalent: "")
            access.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
            access.target = self
            menu.addItem(access)
        }

        let settings = NSMenuItem(title: L10n.Menu.settings, action: #selector(openSettings), keyEquivalent: ",")
        settings.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.Menu.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    /// The main menu is required for ⌘C / ⌘V / ⌘A / ⌘Z to work in text fields.
    private func buildMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L10n.Menu.about, action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        let prefs = NSMenuItem(title: L10n.Menu.settings, action: #selector(openSettings), keyEquivalent: ",")
        prefs.target = self
        appMenu.addItem(prefs)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.Menu.hide, action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: L10n.Menu.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: L10n.Menu.file)
        let newWord = NSMenuItem(title: L10n.Menu.newWord, action: #selector(quickAdd), keyEquivalent: "n")
        newWord.target = self
        fileMenu.addItem(newWord)
        fileMenu.addItem(withTitle: L10n.Menu.closeWindow, action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: L10n.Menu.edit)
        edit.addItem(withTitle: L10n.Menu.undo, action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: L10n.Menu.redo, action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: L10n.Menu.cut, action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L10n.Menu.copy, action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L10n.Menu.paste, action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L10n.Menu.selectAll, action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)

        NSApp.mainMenu = main
    }
}
