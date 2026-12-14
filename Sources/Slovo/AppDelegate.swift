import AppKit
import Carbon.HIToolbox
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let serviceProvider = ServiceProvider()
    private var lastPasteboardChange = NSPasteboard.general.changeCount

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMainMenu()
        buildStatusItem()

        // Context menu: right-click on selected text → "Add to Slovo Dictionary"
        NSApp.servicesProvider = serviceProvider
        NSUpdateDynamicServices()

        // ⌃⌥W — add a word, ⌃⌥D — open the dictionary
        let mods = controlKey | optionKey
        HotKeyCenter.shared.register(keyCode: kVK_ANSI_W, modifiers: mods) { [weak self] in self?.quickAddFromSelection() }
        HotKeyCenter.shared.register(keyCode: kVK_ANSI_D, modifiers: mods) { DictionaryWindowController.shared.show() }

        Task { await TranslatorState.shared.refresh() }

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
        // If an English word was just copied (⌘C), prefill it.
        let pb = NSPasteboard.general
        var prefill: String?
        if pb.changeCount != lastPasteboardChange, let s = pb.string(forType: .string) {
            prefill = TextCleaner.looksLikeEnglish(s)
        }
        lastPasteboardChange = pb.changeCount
        QuickAddController.shared.show(prefill: prefill)
    }

    @objc func setupSelectionAccess() {
        if !SelectionReader.requestPermission() { SelectionReader.openAccessibilitySettings() }
    }

    @objc func openDictionary() { DictionaryWindowController.shared.show() }

    @objc func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            let alert = NSAlert()
            alert.messageText = String(localized: "Couldn't change the launch-at-login setting")
            alert.informativeText = error.localizedDescription + "\n\n"
                + String(localized: "Tip: install the app with scripts/install.sh so it lives in the Applications folder.")
            alert.runModal()
        }
    }

    /// Switches the interface language (nil = follow the system) and relaunches the app.
    @objc func chooseLanguage(_ sender: NSMenuItem) {
        let code = sender.representedObject as? String
        if let code {
            UserDefaults.standard.set([code], forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        }
        let path = Bundle.main.bundlePath
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "sleep 0.6; /usr/bin/open \"$0\"", path]
        try? relaunch.run()
        NSApp.terminate(nil)
    }

    // MARK: Menus

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "character.book.closed.fill", accessibilityDescription: "Slovo")
            image?.isTemplate = true
            button.image = image
            button.toolTip = String(localized: "Slovo — dictionary")
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu == statusItem.menu else { return }
        menu.removeAllItems()

        let add = NSMenuItem(title: String(localized: "Add Word to Dictionary…"), action: #selector(quickAdd), keyEquivalent: "w")
        add.keyEquivalentModifierMask = [.control, .option]
        add.image = NSImage(systemSymbolName: "plus.circle", accessibilityDescription: nil)
        add.target = self
        menu.addItem(add)

        let open = NSMenuItem(title: String(localized: "Open Dictionary"), action: #selector(openDictionary), keyEquivalent: "d")
        open.keyEquivalentModifierMask = [.control, .option]
        open.image = NSImage(systemSymbolName: "book", accessibilityDescription: nil)
        open.target = self
        menu.addItem(open)

        menu.addItem(.separator())

        let store = WordStore.shared
        let stats = NSMenuItem(
            title: String(localized: "Learned \(store.learnedCount) of \(store.words.count) · \(store.toLearnCount) to go"),
            action: nil, keyEquivalent: "")
        stats.isEnabled = false
        menu.addItem(stats)

        menu.addItem(.separator())

        if SelectionReader.isTrusted {
            let ok = NSMenuItem(title: String(localized: "⌃⌥W picks up the selected word ✓"), action: nil, keyEquivalent: "")
            ok.isEnabled = false
            menu.addItem(ok)
        } else {
            let access = NSMenuItem(title: String(localized: "Allow ⌃⌥W to Pick Up the Selected Word…"), action: #selector(setupSelectionAccess), keyEquivalent: "")
            access.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
            access.target = self
            menu.addItem(access)
        }

        let login = NSMenuItem(title: String(localized: "Launch at Login"), action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        login.target = self
        menu.addItem(login)

        menu.addItem(languageMenuItem())

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: String(localized: "Quit Slovo"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func languageMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: String(localized: "Language"), action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "globe", accessibilityDescription: nil)
        let submenu = NSMenu()
        let current = (UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?["AppleLanguages"] as? [String])?.first
        let options: [(String, String?)] = [
            (String(localized: "System Default"), nil),
            ("English", "en"),
            ("Українська", "uk"),
        ]
        for (title, code) in options {
            let option = NSMenuItem(title: title, action: #selector(chooseLanguage(_:)), keyEquivalent: "")
            option.representedObject = code
            option.target = self
            option.state = current == code ? .on : .off
            submenu.addItem(option)
        }
        item.submenu = submenu
        return item
    }

    /// The main menu is required for ⌘C / ⌘V / ⌘A / ⌘Z to work in text fields.
    private func buildMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: String(localized: "About Slovo"), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: String(localized: "Hide Slovo"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: String(localized: "Quit Slovo"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: String(localized: "File"))
        let newWord = NSMenuItem(title: String(localized: "New Word…"), action: #selector(quickAdd), keyEquivalent: "n")
        newWord.target = self
        fileMenu.addItem(newWord)
        fileMenu.addItem(withTitle: String(localized: "Close Window"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: String(localized: "menu.edit", defaultValue: "Edit"))
        edit.addItem(withTitle: String(localized: "Undo"), action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: String(localized: "Redo"), action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: String(localized: "Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: String(localized: "Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: String(localized: "Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: String(localized: "Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)

        NSApp.mainMenu = main
    }
}
