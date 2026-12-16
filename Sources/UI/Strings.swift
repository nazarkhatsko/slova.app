import Foundation

/// Every user-facing string, in one place.
///
/// Keys are stable, semantic identifiers (`quickAdd.title`); the English text is the default value.
/// Translations live in `Resources/<lang>.lproj/Localizable.strings`, plural rules in
/// `Localizable.stringsdict`. To add an interface language, see docs/en/development.md.
public enum L10n {
    public enum Menu {
        public static var addWord: String { String(localized: "menu.addWord", defaultValue: "Add Word to Dictionary…") }
        public static var openDictionary: String { String(localized: "menu.openDictionary", defaultValue: "Open Dictionary") }
        public static func stats(learned: Int, total: Int, toLearn: Int) -> String {
            String(localized: "menu.stats", defaultValue: "Learned \(learned) of \(total) · \(toLearn) to go")
        }
        public static var selectionReady: String { String(localized: "menu.selectionReady", defaultValue: "⌃⌥W picks up the selected word ✓") }
        public static var allowSelection: String { String(localized: "menu.allowSelection", defaultValue: "Allow ⌃⌥W to Pick Up the Selected Word…") }
        public static var quiz: String { String(localized: "menu.quiz", defaultValue: "Start Quiz…") }
        public static var settings: String { String(localized: "menu.settings", defaultValue: "Settings…") }
        public static var about: String { String(localized: "menu.about", defaultValue: "About Slova") }
        public static var hide: String { String(localized: "menu.hide", defaultValue: "Hide Slova") }
        public static var quit: String { String(localized: "menu.quit", defaultValue: "Quit Slova") }
        public static var file: String { String(localized: "menu.file", defaultValue: "File") }
        public static var newWord: String { String(localized: "menu.newWord", defaultValue: "New Word…") }
        public static var closeWindow: String { String(localized: "menu.closeWindow", defaultValue: "Close Window") }
        public static var edit: String { String(localized: "menu.edit", defaultValue: "Edit") }
        public static var undo: String { String(localized: "menu.undo", defaultValue: "Undo") }
        public static var redo: String { String(localized: "menu.redo", defaultValue: "Redo") }
        public static var cut: String { String(localized: "menu.cut", defaultValue: "Cut") }
        public static var copy: String { String(localized: "menu.copy", defaultValue: "Copy") }
        public static var paste: String { String(localized: "menu.paste", defaultValue: "Paste") }
        public static var selectAll: String { String(localized: "menu.selectAll", defaultValue: "Select All") }
        public static var tooltip: String { String(localized: "menu.tooltip", defaultValue: "Slova — dictionary") }
    }

    public enum Service {
        public static var noSelection: String { String(localized: "service.noSelection", defaultValue: "Select a word to add it to the dictionary.") }
    }

    public enum Common {
        public static var pronounce: String { String(localized: "common.pronounce", defaultValue: "Pronounce") }
        public static var edit: String { String(localized: "common.edit", defaultValue: "Edit") }
        public static var delete: String { String(localized: "common.delete", defaultValue: "Delete") }
        public static var cancel: String { String(localized: "common.cancel", defaultValue: "Cancel") }
        public static var save: String { String(localized: "common.save", defaultValue: "Save") }
        public static var download: String { String(localized: "common.download", defaultValue: "Download") }
        public static var detectAutomatically: String { String(localized: "common.detectAutomatically", defaultValue: "Detect automatically") }
    }

    public enum QuickAdd {
        public static var title: String { String(localized: "quickAdd.title", defaultValue: "Add a Word") }
        public static var subtitle: String { String(localized: "quickAdd.subtitle", defaultValue: "to your dictionary") }
        public static var hintSave: String { String(localized: "quickAdd.hint.save", defaultValue: "save") }
        public static var hintClose: String { String(localized: "quickAdd.hint.close", defaultValue: "close") }
        public static var wordPlaceholder: String { String(localized: "quickAdd.wordPlaceholder", defaultValue: "Word or phrase") }
        public static var translationPlaceholder: String { String(localized: "quickAdd.translationPlaceholder", defaultValue: "Translation") }
        public static var notePlaceholder: String { String(localized: "quickAdd.notePlaceholder", defaultValue: "Example or note — optional") }
        public static var autoTranslated: String { String(localized: "quickAdd.autoTranslated", defaultValue: "Translated automatically, offline (Apple Translation)") }
        public static var detected: String { String(localized: "quickAdd.detected", defaultValue: "auto") }
        public static var detectedHelp: String { String(localized: "quickAdd.detectedHelp", defaultValue: "Language detected automatically — click to change") }
        public static var swap: String { String(localized: "quickAdd.swap", defaultValue: "Swap languages") }
        public static var existsNoTranslation: String {
            String(localized: "quickAdd.exists.noTranslation", defaultValue: "Already in your dictionary. Saving will add the translation.")
        }
        public static func exists(_ translation: String) -> String {
            String(localized: "quickAdd.exists", defaultValue: "Already in your dictionary: “\(translation)”")
        }
        public static func existsLearned(_ translation: String) -> String {
            String(localized: "quickAdd.exists.learned", defaultValue: "Already in your dictionary: “\(translation)” · learned")
        }
        public static func packMissing(_ source: String, _ target: String) -> String {
            String(localized: "quickAdd.packMissing", defaultValue: "Auto-translation needs the \(source) → \(target) language pack")
        }
        public static var packUnsupported: String {
            String(localized: "quickAdd.packUnsupported", defaultValue: "Apple Translation can't translate this pair — type the translation yourself")
        }
        /// Plural-aware: "1 word · 0 learned", "5 слів · 2 вивчено".
        public static func footer(words: Int, learned: Int) -> String {
            String(localized: "quickAdd.footer", defaultValue: "\(words) words · \(learned) learned")
        }
        public static var add: String { String(localized: "quickAdd.add", defaultValue: "Add") }
        public static var update: String { String(localized: "quickAdd.update", defaultValue: "Update") }
        public static var added: String { String(localized: "quickAdd.added", defaultValue: "Added to your dictionary") }
        public static var updated: String { String(localized: "quickAdd.updated", defaultValue: "Word updated") }
    }

    public enum Dictionary {
        public static var subtitle: String { String(localized: "dictionary.subtitle", defaultValue: "My vocabulary") }
        public static var statTotal: String { String(localized: "dictionary.stat.total", defaultValue: "Total words") }
        public static var statToLearn: String { String(localized: "dictionary.stat.toLearn", defaultValue: "To learn") }
        public static var statLearned: String { String(localized: "dictionary.stat.learned", defaultValue: "Learned") }
        public static var progress: String { String(localized: "dictionary.progress", defaultValue: "learned") }
        public static var filterLearning: String { String(localized: "dictionary.filter.learning", defaultValue: "Learning") }
        public static var filterLearned: String { String(localized: "dictionary.filter.learned", defaultValue: "Learned") }
        public static var filterAll: String { String(localized: "dictionary.filter.all", defaultValue: "All") }
        public static var allLanguages: String { String(localized: "dictionary.allLanguages", defaultValue: "All languages") }
        public static var showTranslations: String { String(localized: "dictionary.showTranslations", defaultValue: "Show translations") }
        public static var hideTranslations: String { String(localized: "dictionary.hideTranslations", defaultValue: "Hide translations (self-test mode)") }
        public static var addWord: String { String(localized: "dictionary.addWord", defaultValue: "Word") }
        public static var quizHelp: String { String(localized: "dictionary.quizHelp", defaultValue: "Quiz yourself (⌃⌥Q from anywhere)") }
        public static var addWordHelp: String { String(localized: "dictionary.addWordHelp", defaultValue: "Add a word (⌃⌥W from anywhere)") }
        public static var search: String { String(localized: "dictionary.search", defaultValue: "Search") }
        public static func bannerTitle(_ source: String, _ target: String) -> String {
            String(localized: "dictionary.banner.title", defaultValue: "Turn on auto-translation: \(source) → \(target)")
        }
        public static var bannerBody: String {
            String(localized: "dictionary.banner.body", defaultValue: "Download the language pack once. Translation then runs offline on your Mac.")
        }
        public static var emptySearchTitle: String { String(localized: "dictionary.empty.search.title", defaultValue: "Nothing found") }
        public static var emptySearchBody: String { String(localized: "dictionary.empty.search.body", defaultValue: "Try a different search.") }
        public static var emptyLearnedTitle: String { String(localized: "dictionary.empty.learned.title", defaultValue: "Nothing learned yet") }
        public static var emptyLearnedBody: String { String(localized: "dictionary.empty.learned.body", defaultValue: "Tick a word once you've memorized it.") }
        public static var emptyDoneTitle: String { String(localized: "dictionary.empty.done.title", defaultValue: "All learned! 🎉") }
        public static var emptyDoneBody: String { String(localized: "dictionary.empty.done.body", defaultValue: "Add new words to keep going.") }
        public static var emptyTitle: String { String(localized: "dictionary.empty.title", defaultValue: "Your dictionary is empty") }
        public static var emptyBody: String {
            String(localized: "dictionary.empty.body", defaultValue: "Press ⌃⌥W anywhere, or select a word → right-click → Services → “Add to Slova Dictionary”.")
        }
        public static var noTranslation: String { String(localized: "dictionary.row.noTranslation", defaultValue: "no translation") }
        public static var markLearned: String { String(localized: "dictionary.row.markLearned", defaultValue: "Mark as learned") }
        public static var moveBack: String { String(localized: "dictionary.row.moveBack", defaultValue: "Move back to “Learning”") }
        public static var editEllipsis: String { String(localized: "dictionary.row.edit", defaultValue: "Edit…") }
    }

    public enum Edit {
        public static var title: String { String(localized: "edit.title", defaultValue: "Edit Word") }
        public static var word: String { String(localized: "edit.word", defaultValue: "Word") }
        public static var translation: String { String(localized: "edit.translation", defaultValue: "Translation") }
        public static var note: String { String(localized: "edit.note", defaultValue: "Note") }
        public static var notePlaceholder: String { String(localized: "edit.notePlaceholder", defaultValue: "Example or note") }
        public static var learned: String { String(localized: "edit.learned", defaultValue: "Learned") }
    }

    public enum Settings {
        public static var title: String { String(localized: "settings.title", defaultValue: "Settings") }
        public static var sectionLanguages: String { String(localized: "settings.section.languages", defaultValue: "Words & translation") }
        public static var wordLanguage: String { String(localized: "settings.wordLanguage", defaultValue: "Language of new words") }
        public static var wordLanguageFooter: String {
            String(localized: "settings.wordLanguage.footer",
                   defaultValue: "Slova detects the language of every word you add. Choose a language to always use it instead. You can also change it for a single word in the quick-add panel.")
        }
        public static var translateInto: String { String(localized: "settings.translateInto", defaultValue: "Translate into") }
        public static var packs: String { String(localized: "settings.packs", defaultValue: "Offline language packs") }
        public static var packsManage: String { String(localized: "settings.packs.manage", defaultValue: "Manage in System Settings…") }
        public static var packInstalled: String { String(localized: "settings.packs.installed", defaultValue: "Downloaded") }
        public static var packMissing: String { String(localized: "settings.packs.missing", defaultValue: "Not downloaded") }
        public static var packUnsupported: String { String(localized: "settings.packs.unsupported", defaultValue: "Not supported") }
        public static var sectionInterface: String { String(localized: "settings.section.interface", defaultValue: "Interface") }
        public static var appLanguage: String { String(localized: "settings.appLanguage", defaultValue: "App language") }
        public static func appLanguageSystem(_ current: String) -> String {
            String(localized: "settings.appLanguage.system", defaultValue: "Automatic (\(current))")
        }
        public static var appLanguageFooter: String {
            String(localized: "settings.appLanguage.footer", defaultValue: "By default Slova follows your Mac's language.")
        }
        public static var restartNeeded: String { String(localized: "settings.restartNeeded", defaultValue: "Restart Slova to switch the language.") }
        public static var restart: String { String(localized: "settings.restart", defaultValue: "Restart Now") }
        public static var appearance: String { String(localized: "settings.appearance", defaultValue: "Appearance") }
        public static var appearanceSystem: String { String(localized: "settings.appearance.system", defaultValue: "Auto") }
        public static var appearanceLight: String { String(localized: "settings.appearance.light", defaultValue: "Light") }
        public static var appearanceDark: String { String(localized: "settings.appearance.dark", defaultValue: "Dark") }
        public static var sectionGeneral: String { String(localized: "settings.section.general", defaultValue: "General") }
        public static var launchAtLogin: String { String(localized: "settings.launchAtLogin", defaultValue: "Launch at login") }
        public static var selection: String { String(localized: "settings.selection", defaultValue: "⌃⌥W picks up the selected word") }
        public static var selectionGranted: String { String(localized: "settings.selection.granted", defaultValue: "Allowed") }
        public static var selectionGrant: String { String(localized: "settings.selection.grant", defaultValue: "Allow…") }
        public static var sectionShortcuts: String { String(localized: "settings.section.shortcuts", defaultValue: "Shortcuts") }
        public static var shortcutAdd: String { String(localized: "settings.shortcut.add", defaultValue: "Add a word") }
        public static var shortcutOpen: String { String(localized: "settings.shortcut.open", defaultValue: "Open the dictionary") }
        public static var shortcutQuiz: String { String(localized: "settings.shortcut.quiz", defaultValue: "Start a quiz") }
        public static var loginFailed: String { String(localized: "settings.loginFailed", defaultValue: "Couldn't change the launch-at-login setting") }
        public static var loginFailedTip: String {
            String(localized: "settings.loginFailed.tip", defaultValue: "Tip: install the app with scripts/install.sh so it lives in the Applications folder.")
        }
    }

    /// The main window's sections.
    public enum Main {
        public static var dictionary: String { String(localized: "main.dictionary", defaultValue: "Dictionary") }
        public static var dictionaryHelp: String {
            String(localized: "main.dictionaryHelp", defaultValue: "Your words (⌃⌥D from anywhere)")
        }
    }

    public enum Quiz {
        public static var title: String { String(localized: "quiz.title", defaultValue: "Quiz") }
        public static var subtitle: String { String(localized: "quiz.subtitle", defaultValue: "Flashcards with the words you're learning") }
        public static func due(_ count: Int) -> String {
            String(localized: "quiz.due", defaultValue: "\(count) words to review")
        }
        public static var modeCards: String { String(localized: "quiz.mode.cards", defaultValue: "Cards") }
        public static var modeCardsHint: String { String(localized: "quiz.mode.cards.hint", defaultValue: "Flip the card and say whether you remembered.") }
        public static var modeChoice: String { String(localized: "quiz.mode.choice", defaultValue: "Multiple choice") }
        public static var modeChoiceHint: String { String(localized: "quiz.mode.choice.hint", defaultValue: "Pick the right translation out of four.") }
        public static var start: String { String(localized: "quiz.start", defaultValue: "Start") }
        public static var practiceAnyway: String { String(localized: "quiz.practiceAnyway", defaultValue: "Practice Anyway") }
        public static var caughtUpTitle: String { String(localized: "quiz.caughtUp.title", defaultValue: "All caught up") }
        public static var caughtUpBody: String {
            String(localized: "quiz.caughtUp.body", defaultValue: "No words are due right now. Come back later, or practice anyway.")
        }
        public static var emptyTitle: String { String(localized: "quiz.empty.title", defaultValue: "Nothing to quiz yet") }
        public static var emptyBody: String {
            String(localized: "quiz.empty.body", defaultValue: "Add words with a translation and they'll show up here.")
        }
        public static var howItWorks: String {
            String(localized: "quiz.howItWorks", defaultValue: "Words you remember come back later and later; after five right answers in a row they're marked learned. Words you forget come back right away.")
        }
        public static func progress(_ position: Int, of total: Int) -> String {
            String(localized: "quiz.progress", defaultValue: "\(position) of \(total)")
        }
        public static var reveal: String { String(localized: "quiz.reveal", defaultValue: "Show Translation") }
        public static var forgot: String { String(localized: "quiz.forgot", defaultValue: "Forgot") }
        public static var remembered: String { String(localized: "quiz.remembered", defaultValue: "Remembered") }
        public static var next: String { String(localized: "quiz.next", defaultValue: "Next") }
        public static var correct: String { String(localized: "quiz.correct", defaultValue: "Correct!") }
        public static func answerWas(_ answer: String) -> String {
            String(localized: "quiz.answerWas", defaultValue: "The answer is \(answer)")
        }
        public static var hintFlip: String { String(localized: "quiz.hint.flip", defaultValue: "flip") }
        public static var hintPick: String { String(localized: "quiz.hint.pick", defaultValue: "pick") }
        public static var resultsTitle: String { String(localized: "quiz.results.title", defaultValue: "Session complete") }
        public static var resultsRemembered: String { String(localized: "quiz.results.remembered", defaultValue: "remembered") }
        public static var resultsMissed: String { String(localized: "quiz.results.missed", defaultValue: "to repeat") }
        public static var resultsMissedHeader: String { String(localized: "quiz.results.missedHeader", defaultValue: "Words to repeat") }
        public static var resultsPerfect: String { String(localized: "quiz.results.perfect", defaultValue: "You remembered every word. Great job!") }
        public static var repeatMissed: String { String(localized: "quiz.repeatMissed", defaultValue: "Repeat Missed") }
        public static var done: String { String(localized: "quiz.done", defaultValue: "Done") }
    }

    /// Texts on the README banner (rendered by DocsRenderer).
    public enum Docs {
        public static var tagline: String { String(localized: "docs.tagline", defaultValue: "Build your vocabulary in any language — one word at a time.") }
        public static var chipAdd: String { String(localized: "docs.chip.add", defaultValue: "⌃⌥W add from anywhere") }
        public static var chipLanguages: String { String(localized: "docs.chip.languages", defaultValue: "Any language") }
        public static var chipOffline: String { String(localized: "docs.chip.offline", defaultValue: "Offline translation") }
        public static var chipChecklist: String { String(localized: "docs.chip.checklist", defaultValue: "Learning checklist") }
    }
}
