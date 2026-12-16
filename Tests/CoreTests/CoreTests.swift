import Foundation
import Testing
@testable import Core

// MARK: - Helpers

private func tempDirectory() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("slova-tests-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

private func scratchDefaults() -> UserDefaults {
    UserDefaults(suiteName: "slova-tests-\(UUID().uuidString)")!
}

// MARK: - Text

@Suite struct TextCleanerTests {
    @Test func trimsPunctuationAndWhitespace() {
        #expect(TextCleaner.clean("  «serendipity», \n") == "serendipity")
        #expect(TextCleaner.clean("well-known") == "well-known")
        #expect(TextCleaner.clean("don't!") == "don't")
        #expect(TextCleaner.clean("la   sobremesa") == "la sobremesa")
    }

    @Test func rejectsEmptyAndLongText() {
        #expect(TextCleaner.clean("   ...  ") == nil)
        #expect(TextCleaner.clean(String(repeating: "a", count: 81)) == nil)
    }

    @Test func clipboardPrefillNeedsAShortWordWithLetters() {
        #expect(TextCleaner.looksLikeWord("Fernweh") == "Fernweh")
        #expect(TextCleaner.looksLikeWord("12345") == nil)
        #expect(TextCleaner.looksLikeWord("one two three four five") == nil)
    }
}

// MARK: - Languages

@Suite struct LanguagesTests {
    @Test func normalizesCodes() {
        #expect(Languages.code(for: "en-US") == "en")
        #expect(Languages.code(for: "zh-Hans-CN") == "zh-Hans")
        #expect(Languages.code(for: "zh-TW") == "zh-Hant")
        #expect(Languages.badge("zh-Hans") == "ZH")
    }

    @Test func namesFollowTheLocaleAndAreCapitalized() {
        #expect(Languages.name("es", locale: Locale(identifier: "en")) == "Spanish")
        #expect(Languages.name("es", locale: Locale(identifier: "uk")) == "Іспанська")
        #expect(Languages.nativeName("uk") == "Українська")
    }

    @Test func detectsConfidentLanguages() {
        let candidates = ["en", "es", "de", "uk"]
        #expect(LanguageDetector.detect("la mariposa vuela", candidates: candidates, priors: [:]) == "es")
        #expect(LanguageDetector.detect("метелик", candidates: candidates, priors: [:]) == "uk")
    }
}

@Suite struct LanguagePairResolverTests {
    @Test func fixedSourceIsNotDetected() {
        let resolver = LanguagePairResolver(fixedSource: "de", target: "uk", fallbackSource: "en", preferredLanguages: ["uk"])
        let result = resolver.resolve("serendipity")
        #expect(result.pair == LanguagePair(source: "de", target: "uk"))
        #expect(!result.detected)
    }

    @Test func emptyTermIsNotMarkedDetected() {
        let resolver = LanguagePairResolver(fixedSource: nil, target: "uk", fallbackSource: "en", preferredLanguages: ["uk"])
        #expect(!resolver.resolve("  ").detected)
    }

    @Test func targetNeverEqualsSource() {
        let resolver = LanguagePairResolver(fixedSource: nil, target: "uk", fallbackSource: "en", preferredLanguages: ["uk", "en"])
        #expect(resolver.target(avoiding: "es") == "uk")
        #expect(resolver.target(avoiding: "uk") == "en")
        let lonely = LanguagePairResolver(fixedSource: nil, target: "en", fallbackSource: "en", preferredLanguages: ["en"])
        #expect(lonely.target(avoiding: "en") == "uk")
    }
}

// MARK: - Store

@MainActor
@Suite struct WordStoreTests {
    @Test func addsAndUpdatesTheSameWordInTheSameLanguage() {
        let store = WordStore(directory: tempDirectory())
        let enUk = LanguagePair(source: "en", target: "uk")
        #expect(store.add(term: " Pan ", translation: "каструля", note: "", pair: enUk) == .added)
        #expect(store.add(term: "pan", translation: "сковорідка", note: "a note", pair: enUk) == .updated)
        // Same spelling, other language: a different word.
        #expect(store.add(term: "pan", translation: "хліб", note: "", pair: LanguagePair(source: "es", target: "uk")) == .added)

        #expect(store.words.count == 2)
        let english = store.word(matching: "PAN", language: "en")
        #expect(english?.term == "Pan")
        #expect(english?.translation == "сковорідка")
        #expect(english?.note == "a note")
    }

    @Test func emptyTranslationDoesNotOverwrite() {
        let store = WordStore(directory: tempDirectory())
        let pair = LanguagePair(source: "en", target: "uk")
        store.add(term: "thrive", translation: "процвітати", note: "", pair: pair)
        store.add(term: "thrive", translation: "", note: "", pair: pair)
        #expect(store.words.first?.translation == "процвітати")
    }

    @Test func persistsAcrossInstances() {
        let dir = tempDirectory()
        let store = WordStore(directory: dir)
        store.add(term: "eloquent", translation: "красномовний", note: "", pair: LanguagePair(source: "en", target: "uk"))
        store.toggleLearned(store.words[0].id)

        let reloaded = WordStore(directory: dir)
        #expect(reloaded.words.count == 1)
        #expect(reloaded.words[0].learned)
        #expect(reloaded.words[0].learnedAt != nil)
    }

    @Test func readsDictionariesWithoutLanguageFields() throws {
        let dir = tempDirectory()
        let legacy = #"[{"term":"candid","translation":"відвертий","createdAt":"2025-01-01T10:00:00Z"}]"#
        try Data(legacy.utf8).write(to: dir.appendingPathComponent("words.json"))
        let store = WordStore(directory: dir)
        #expect(store.words.first?.pair == LanguagePair(source: "en", target: "uk"))
    }

    @Test func keepsABackupOfABrokenFile() throws {
        let dir = tempDirectory()
        try Data("not json".utf8).write(to: dir.appendingPathComponent("words.json"))
        let store = WordStore(directory: dir)
        #expect(store.words.isEmpty)
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        #expect(files.contains { $0.hasPrefix("words.broken-") })
    }

    @Test func filtersSearchesAndSorts() {
        let store = WordStore(directory: tempDirectory())
        let enUk = LanguagePair(source: "en", target: "uk")
        store.add(term: "candid", translation: "відвертий", note: "", pair: enUk)
        store.add(term: "aprender", translation: "вчити", note: "", pair: LanguagePair(source: "es", target: "uk"))
        store.add(term: "café", translation: "кав'ярня", note: "", pair: enUk)
        store.toggleLearned(store.word(matching: "candid", language: "en")!.id)

        #expect(store.words(filter: .toLearn).map(\.term) == ["café", "aprender"])
        #expect(store.words(filter: .learned).map(\.term) == ["candid"])
        #expect(store.words(filter: .all).last?.term == "candid") // learned words go last
        #expect(store.words(filter: .all, language: "es").map(\.term) == ["aprender"])
        #expect(store.words(filter: .all, query: "CAFE").map(\.term) == ["café"]) // case and accents ignored
        #expect(store.words(filter: .all, query: "вчи").map(\.term) == ["aprender"]) // searches translations
        #expect(store.count(for: .toLearn) == 2)
        #expect(store.sourceLanguages == ["en", "es"])
        #expect(store.mixesLanguages)
    }
}

// MARK: - Preferences

@MainActor
@Suite struct PreferencesTests {
    @Test func defaultsAndPersistence() {
        let defaults = scratchDefaults()
        let prefs = Preferences(defaults: defaults, defaultTarget: "uk")
        #expect(prefs.sourceLanguage == Preferences.automatic)
        #expect(prefs.fixedSourceLanguage == nil)
        #expect(prefs.targetLanguage == "uk")
        #expect(prefs.appearance == .system)
        // The default target isn't saved until the user picks one.
        #expect(defaults.string(forKey: "targetLanguage") == nil)

        prefs.sourceLanguage = "es"
        prefs.appearance = .dark
        let reloaded = Preferences(defaults: defaults, defaultTarget: "en")
        #expect(reloaded.fixedSourceLanguage == "es")
        #expect(reloaded.appearance == .dark)
        #expect(reloaded.targetLanguage == "en")
    }

    @Test func mainPairUsesTheLastLanguage() {
        let store = WordStore(directory: tempDirectory())
        store.add(term: "aprender", translation: "", note: "", pair: LanguagePair(source: "es", target: "uk"))
        let prefs = Preferences(defaults: scratchDefaults(), defaultTarget: "uk")
        #expect(prefs.mainPair(store: store) == LanguagePair(source: "es", target: "uk"))
        prefs.lastSourceLanguage = "de"
        #expect(prefs.mainPair(store: store) == LanguagePair(source: "de", target: "uk"))
        prefs.sourceLanguage = "fr"
        #expect(prefs.mainPair(store: store) == LanguagePair(source: "fr", target: "uk"))
    }
}

// MARK: - Migration

@Suite struct LegacyMigrationTests {
    @Test func copiesTheOldDictionaryOnce() throws {
        let support = tempDirectory()
        let old = support.appendingPathComponent("Slo" + "vo")
        try FileManager.default.createDirectory(at: old, withIntermediateDirectories: true)
        try Data("[]".utf8).write(to: old.appendingPathComponent("words.json"))
        let defaults = scratchDefaults()

        LegacyMigration.run(defaults: defaults, bundleIdentifier: "test.slova", supportDirectory: support)
        #expect(FileManager.default.fileExists(atPath: support.appendingPathComponent("Slova/words.json").path))
        #expect(defaults.bool(forKey: "migratedLegacyApp"))
    }
}
