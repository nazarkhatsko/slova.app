import AppKit
import Core
import Platform
import UI

/// Commands the menus trigger (implemented by the app delegate).
@MainActor
@objc protocol AppCommands {
    func quickAdd()
    func openDictionary()
    func openQuiz()
    func openSettings()
    func setupSelectionAccess()
}

/// The menu-bar icon and its menu, rebuilt each time it opens so the stats are current.
@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    private let statusItem: NSStatusItem
    private let store: WordStore
    private weak var commands: AppCommands?

    init(store: WordStore, commands: AppCommands) {
        self.store = store
        self.commands = commands
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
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
        menu.removeAllItems()
        menu.addItem(item(L10n.Menu.addWord, #selector(AppCommands.quickAdd), key: "w", modifiers: [.control, .option], symbol: "plus.circle"))
        menu.addItem(item(L10n.Menu.openDictionary, #selector(AppCommands.openDictionary), key: "d", modifiers: [.control, .option], symbol: "book"))
        let quiz = item(L10n.Menu.quiz, #selector(AppCommands.openQuiz), key: "q", modifiers: [.control, .option],
                        symbol: "rectangle.on.rectangle.angled")
        let due = store.dueCount()
        if due > 0 { quiz.badge = NSMenuItemBadge(count: due) }
        menu.addItem(quiz)
        menu.addItem(.separator())

        menu.addItem(disabled(L10n.Menu.stats(learned: store.learnedCount, total: store.words.count, toLearn: store.toLearnCount)))
        menu.addItem(.separator())

        if SelectionReader.isTrusted {
            menu.addItem(disabled(L10n.Menu.selectionReady))
        } else {
            menu.addItem(item(L10n.Menu.allowSelection, #selector(AppCommands.setupSelectionAccess), symbol: "exclamationmark.triangle"))
        }
        menu.addItem(item(L10n.Menu.settings, #selector(AppCommands.openSettings), key: ",", symbol: "gearshape"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.Menu.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func item(_ title: String, _ action: Selector, key: String = "",
                      modifiers: NSEvent.ModifierFlags = .command, symbol: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        item.target = commands
        return item
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}

/// The main menu. Required for ⌘C / ⌘V / ⌘A / ⌘Z to work in text fields.
@MainActor
enum MainMenu {
    static func make(commands: AppCommands) -> NSMenu {
        let main = NSMenu()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L10n.Menu.about, action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(command(L10n.Menu.settings, #selector(AppCommands.openSettings), key: ",", target: commands))
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.Menu.hide, action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: L10n.Menu.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        main.addItem(submenu(appMenu))

        let fileMenu = NSMenu(title: L10n.Menu.file)
        fileMenu.addItem(command(L10n.Menu.newWord, #selector(AppCommands.quickAdd), key: "n", target: commands))
        fileMenu.addItem(command(L10n.Menu.quiz, #selector(AppCommands.openQuiz), key: "", target: commands))
        fileMenu.addItem(withTitle: L10n.Menu.closeWindow, action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(submenu(fileMenu))

        let edit = NSMenu(title: L10n.Menu.edit)
        edit.addItem(withTitle: L10n.Menu.undo, action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: L10n.Menu.redo, action: Selector(("redo:")), keyEquivalent: "z").keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: L10n.Menu.cut, action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L10n.Menu.copy, action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L10n.Menu.paste, action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L10n.Menu.selectAll, action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        main.addItem(submenu(edit))

        return main
    }

    private static func command(_ title: String, _ action: Selector, key: String, target: AppCommands) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }

    private static func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem()
        item.submenu = menu
        return item
    }
}
