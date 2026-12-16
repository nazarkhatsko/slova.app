import Foundation

/// Every user-facing string, in one place.
///
/// Keys are stable, semantic identifiers (`quickAdd.title`); the English text is the default value.
/// Translations live in `Resources/<lang>.lproj/Localizable.strings`, plural rules in
/// `Localizable.stringsdict`. To add an interface language, see docs/en/development.md.
enum L10n {
    enum Menu {
        static var addWord: String { String(localized: "menu.addWord", defaultValue: "Add Word to Dictionary…") }
        static var openDictionary: String { String(localized: "menu.openDictionary", defaultValue: "Open Dictionary") }
        static func stats(learned: Int, total: Int, toLearn: Int) -> String {
            String(localized: "menu.stats", defaultValue: "Learned \(learned) of \(total) · \(toLearn) to go")
        }
        static var selectionReady: String { String(localized: "menu.selectionReady", defaultValue: "⌃⌥W picks up the selected word ✓") }
        static var allowSelection: String { String(localized: "menu.allowSelection", defaultValue: "Allow ⌃⌥W to Pick Up the Selected Word…") }
        static var settings: String { String(localized: "menu.settings", defaultValue: "Settings…") }
        static var about: String { String(localized: "menu.about", defaultValue: "About Slova") }
        static var hide: String { String(localized: "menu.hide", defaultValue: "Hide Slova") }
        static var quit: String { String(localized: "menu.quit", defaultValue: "Quit Slova") }
        static var file: String { String(localized: "menu.file", defaultValue: "File") }
        static var newWord: String { String(localized: "menu.newWord", defaultValue: "New Word…") }
        static var closeWindow: String { String(localized: "menu.closeWindow", defaultValue: "Close Window") }
        static var edit: String { String(localized: "menu.edit", defaultValue: "Edit") }
        static var undo: String { String(localized: "menu.undo", defaultValue: "Undo") }
        static var redo: String { String(localized: "menu.redo", defaultValue: "Redo") }
        static var cut: String { String(localized: "menu.cut", defaultValue: "Cut") }
        static var copy: String { String(localized: "menu.copy", defaultValue: "Copy") }
        static var paste: String { String(localized: "menu.paste", defaultValue: "Paste") }
        static var selectAll: String { String(localized: "menu.selectAll", defaultValue: "Select All") }
        static var tooltip: String { String(localized: "menu.tooltip", defaultValue: "Slova — dictionary") }
    }

    enum Service {
        static var noSelection: String { String(localized: "service.noSelection", defaultValue: "Select a word to add it to the dictionary.") }
    }

    enum Common {
        static var pronounce: String { String(localized: "common.pronounce", defaultValue: "Pronounce") }
        static var edit: String { String(localized: "common.edit", defaultValue: "Edit") }
        static var delete: String { String(localized: "common.delete", defaultValue: "Delete") }
        static var cancel: String { String(localized: "common.cancel", defaultValue: "Cancel") }
        static var save: String { String(localized: "common.save", defaultValue: "Save") }
        static var download: String { String(localized: "common.download", defaultValue: "Download") }
        static var detectAutomatically: String { String(localized: "common.detectAutomatically", defaultValue: "Detect automatically") }
    }

    enum QuickAdd {
        static var title: String { String(localized: "quickAdd.title", defaultValue: "Add a Word") }
        static var subtitle: String { String(localized: "quickAdd.subtitle", defaultValue: "to your dictionary") }
        static var hintSave: String { String(localized: "quickAdd.hint.save", defaultValue: "save") }
        static var hintClose: String { String(localized: "quickAdd.hint.close", defaultValue: "close") }
        static var wordPlaceholder: String { String(localized: "quickAdd.wordPlaceholder", defaultValue: "Word or phrase") }
        static var translationPlaceholder: String { String(localized: "quickAdd.translationPlaceholder", defaultValue: "Translation") }
        static var notePlaceholder: String { String(localized: "quickAdd.notePlaceholder", defaultValue: "Example or note — optional") }
        static var autoTranslated: String { String(localized: "quickAdd.autoTranslated", defaultValue: "Translated automatically, offline (Apple Translation)") }
        static var detected: String { String(localized: "quickAdd.detected", defaultValue: "auto") }
        static var detectedHelp: String { String(localized: "quickAdd.detectedHelp", defaultValue: "Language detected automatically — click to change") }
        static var swap: String { String(localized: "quickAdd.swap", defaultValue: "Swap languages") }
        static var existsNoTranslation: String {
            String(localized: "quickAdd.exists.noTranslation", defaultValue: "Already in your dictionary. Saving will add the translation.")
        }
        static func exists(_ translation: String) -> String {
            String(localized: "quickAdd.exists", defaultValue: "Already in your dictionary: “\(translation)”")
        }
        static func existsLearned(_ translation: String) -> String {
            String(localized: "quickAdd.exists.learned", defaultValue: "Already in your dictionary: “\(translation)” · learned")
        }
        static func packMissing(_ source: String, _ target: String) -> String {
            String(localized: "quickAdd.packMissing", defaultValue: "Auto-translation needs the \(source) → \(target) language pack")
        }
        static var packUnsupported: String {
            String(localized: "quickAdd.packUnsupported", defaultValue: "Apple Translation can't translate this pair — type the translation yourself")
        }
        /// Plural-aware: "1 word · 0 learned", "5 слів · 2 вивчено".
        static func footer(words: Int, learned: Int) -> String {
            String(localized: "quickAdd.footer", defaultValue: "\(words) words · \(learned) learned")
        }
        static var add: String { String(localized: "quickAdd.add", defaultValue: "Add") }
        static var update: String { String(localized: "quickAdd.update", defaultValue: "Update") }
        static var added: String { String(localized: "quickAdd.added", defaultValue: "Added to your dictionary") }
        static var updated: String { String(localized: "quickAdd.updated", defaultValue: "Word updated") }
    }

    enum Dictionary {
        static var subtitle: String { String(localized: "dictionary.subtitle", defaultValue: "My vocabulary") }
        static var statTotal: String { String(localized: "dictionary.stat.total", defaultValue: "Total words") }
        static var statToLearn: String { String(localized: "dictionary.stat.toLearn", defaultValue: "To learn") }
        static var statLearned: String { String(localized: "dictionary.stat.learned", defaultValue: "Learned") }
        static var progress: String { String(localized: "dictionary.progress", defaultValue: "learned") }
        static var filterLearning: String { String(localized: "dictionary.filter.learning", defaultValue: "Learning") }
        static var filterLearned: String { String(localized: "dictionary.filter.learned", defaultValue: "Learned") }
        static var filterAll: String { String(localized: "dictionary.filter.all", defaultValue: "All") }
        static var allLanguages: String { String(localized: "dictionary.allLanguages", defaultValue: "All languages") }
        static var showTranslations: String { String(localized: "dictionary.showTranslations", defaultValue: "Show translations") }
        static var hideTranslations: String { String(localized: "dictionary.hideTranslations", defaultValue: "Hide translations (self-test mode)") }
        static var addWord: String { String(localized: "dictionary.addWord", defaultValue: "Word") }
        static var addWordHelp: String { String(localized: "dictionary.addWordHelp", defaultValue: "Add a word (⌃⌥W from anywhere)") }
        static var search: String { String(localized: "dictionary.search", defaultValue: "Search") }
        static func bannerTitle(_ source: String, _ target: String) -> String {
            String(localized: "dictionary.banner.title", defaultValue: "Turn on auto-translation: \(source) → \(target)")
        }
        static var bannerBody: String {
            String(localized: "dictionary.banner.body", defaultValue: "Download the language pack once. Translation then runs offline on your Mac.")
        }
        static var emptySearchTitle: String { String(localized: "dictionary.empty.search.title", defaultValue: "Nothing found") }
        static var emptySearchBody: String { String(localized: "dictionary.empty.search.body", defaultValue: "Try a different search.") }
        static var emptyLearnedTitle: String { String(localized: "dictionary.empty.learned.title", defaultValue: "Nothing learned yet") }
        static var emptyLearnedBody: String { String(localized: "dictionary.empty.learned.body", defaultValue: "Tick a word once you've memorized it.") }
        static var emptyDoneTitle: String { String(localized: "dictionary.empty.done.title", defaultValue: "All learned! 🎉") }
        static var emptyDoneBody: String { String(localized: "dictionary.empty.done.body", defaultValue: "Add new words to keep going.") }
        static var emptyTitle: String { String(localized: "dictionary.empty.title", defaultValue: "Your dictionary is empty") }
        static var emptyBody: String {
            String(localized: "dictionary.empty.body", defaultValue: "Press ⌃⌥W anywhere, or select a word → right-click → Services → “Add to Slova Dictionary”.")
        }
        static var noTranslation: String { String(localized: "dictionary.row.noTranslation", defaultValue: "no translation") }
        static var markLearned: String { String(localized: "dictionary.row.markLearned", defaultValue: "Mark as learned") }
        static var moveBack: String { String(localized: "dictionary.row.moveBack", defaultValue: "Move back to “Learning”") }
        static var editEllipsis: String { String(localized: "dictionary.row.edit", defaultValue: "Edit…") }
    }

    enum Edit {
        static var title: String { String(localized: "edit.title", defaultValue: "Edit Word") }
        static var word: String { String(localized: "edit.word", defaultValue: "Word") }
        static var translation: String { String(localized: "edit.translation", defaultValue: "Translation") }
        static var note: String { String(localized: "edit.note", defaultValue: "Note") }
        static var notePlaceholder: String { String(localized: "edit.notePlaceholder", defaultValue: "Example or note") }
        static var learned: String { String(localized: "edit.learned", defaultValue: "Learned") }
    }

    enum Settings {
        static var title: String { String(localized: "settings.title", defaultValue: "Settings") }
        static var sectionLanguages: String { String(localized: "settings.section.languages", defaultValue: "Words & translation") }
        static var wordLanguage: String { String(localized: "settings.wordLanguage", defaultValue: "Language of new words") }
        static var wordLanguageFooter: String {
            String(localized: "settings.wordLanguage.footer",
                   defaultValue: "Slova detects the language of every word you add. Choose a language to always use it instead. You can also change it for a single word in the quick-add panel.")
        }
        static var translateInto: String { String(localized: "settings.translateInto", defaultValue: "Translate into") }
        static var packs: String { String(localized: "settings.packs", defaultValue: "Offline language packs") }
        static var packsManage: String { String(localized: "settings.packs.manage", defaultValue: "Manage in System Settings…") }
        static var packInstalled: String { String(localized: "settings.packs.installed", defaultValue: "Downloaded") }
        static var packMissing: String { String(localized: "settings.packs.missing", defaultValue: "Not downloaded") }
        static var packUnsupported: String { String(localized: "settings.packs.unsupported", defaultValue: "Not supported") }
        static var sectionInterface: String { String(localized: "settings.section.interface", defaultValue: "Interface") }
        static var appLanguage: String { String(localized: "settings.appLanguage", defaultValue: "App language") }
        static func appLanguageSystem(_ current: String) -> String {
            String(localized: "settings.appLanguage.system", defaultValue: "Automatic (\(current))")
        }
        static var appLanguageFooter: String {
            String(localized: "settings.appLanguage.footer", defaultValue: "By default Slova follows your Mac's language.")
        }
        static var restartNeeded: String { String(localized: "settings.restartNeeded", defaultValue: "Restart Slova to switch the language.") }
        static var restart: String { String(localized: "settings.restart", defaultValue: "Restart Now") }
        static var appearance: String { String(localized: "settings.appearance", defaultValue: "Appearance") }
        static var appearanceSystem: String { String(localized: "settings.appearance.system", defaultValue: "Auto") }
        static var appearanceLight: String { String(localized: "settings.appearance.light", defaultValue: "Light") }
        static var appearanceDark: String { String(localized: "settings.appearance.dark", defaultValue: "Dark") }
        static var sectionGeneral: String { String(localized: "settings.section.general", defaultValue: "General") }
        static var launchAtLogin: String { String(localized: "settings.launchAtLogin", defaultValue: "Launch at login") }
        static var selection: String { String(localized: "settings.selection", defaultValue: "⌃⌥W picks up the selected word") }
        static var selectionGranted: String { String(localized: "settings.selection.granted", defaultValue: "Allowed") }
        static var selectionGrant: String { String(localized: "settings.selection.grant", defaultValue: "Allow…") }
        static var sectionShortcuts: String { String(localized: "settings.section.shortcuts", defaultValue: "Shortcuts") }
        static var shortcutAdd: String { String(localized: "settings.shortcut.add", defaultValue: "Add a word") }
        static var shortcutOpen: String { String(localized: "settings.shortcut.open", defaultValue: "Open the dictionary") }
        static var loginFailed: String { String(localized: "settings.loginFailed", defaultValue: "Couldn't change the launch-at-login setting") }
        static var loginFailedTip: String {
            String(localized: "settings.loginFailed.tip", defaultValue: "Tip: install the app with scripts/install.sh so it lives in the Applications folder.")
        }
    }

    /// Texts on the README banner (rendered by DocsRenderer).
    enum Docs {
        static var tagline: String { String(localized: "docs.tagline", defaultValue: "Build your vocabulary in any language — one word at a time.") }
        static var chipAdd: String { String(localized: "docs.chip.add", defaultValue: "⌃⌥W add from anywhere") }
        static var chipLanguages: String { String(localized: "docs.chip.languages", defaultValue: "Any language") }
        static var chipOffline: String { String(localized: "docs.chip.offline", defaultValue: "Offline translation") }
        static var chipChecklist: String { String(localized: "docs.chip.checklist", defaultValue: "Learning checklist") }
    }
}
