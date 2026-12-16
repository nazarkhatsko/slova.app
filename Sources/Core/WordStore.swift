import Foundation
import Observation

/// The dictionary: words in memory, persisted as JSON.
@MainActor
@Observable
public final class WordStore {
    public enum AddResult: Sendable { case added, updated }

    public private(set) var words: [Word] = []

    /// Where the dictionary is saved.
    public let fileURL: URL

    /// ~/Library/Application Support/Slova
    public nonisolated static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Slova", isDirectory: true)
    }

    public init(directory: URL = WordStore.defaultDirectory) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("words.json")
        load()
    }

    // MARK: Queries

    public var learnedCount: Int { words.lazy.filter(\.learned).count }
    public var toLearnCount: Int { words.count - learnedCount }
    public var progress: Double { words.isEmpty ? 0 : Double(learnedCount) / Double(words.count) }

    public func count(for filter: WordFilter) -> Int {
        switch filter {
        case .toLearn: toLearnCount
        case .learned: learnedCount
        case .all: words.count
        }
    }

    /// Words for a dictionary tab, optionally of one language and matching a search query, in display order.
    public func words(filter: WordFilter, language: String? = nil, query: String = "") -> [Word] {
        let q = Self.normalize(query)
        return words
            .filter { filter.includes($0) && (language == nil || $0.sourceLanguage == language) }
            .filter { q.isEmpty || Self.normalize($0.term).contains(q) || Self.normalize($0.translation).contains(q) }
            .sorted(by: filter.areInOrder)
    }

    /// Words due for a quiz now.
    public func dueCount(at now: Date = Date()) -> Int {
        words.lazy.filter { $0.isQuizzable && Review.isDue($0, at: now) }.count
    }

    /// Words that can be quizzed at all (still learning, with a translation).
    public var quizzableCount: Int { words.lazy.filter(\.isQuizzable).count }

    /// Languages of the words in the dictionary, most used first.
    public var sourceLanguages: [String] {
        Dictionary(grouping: words, by: \.sourceLanguage)
            .sorted { $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.key < $1.key }
            .map(\.key)
    }

    /// Whether the dictionary mixes languages (rows then show an "ES → UK" tag).
    public var mixesLanguages: Bool {
        sourceLanguages.count > 1 || Set(words.map(\.targetLanguage)).count > 1
    }

    /// The translation language used most, if any.
    public var mostCommonTarget: String? {
        Dictionary(grouping: words, by: \.targetLanguage).max { $0.value.count < $1.value.count }?.key
    }

    /// How often each source language is used — a prior for language detection.
    public var sourceLanguageWeights: [String: Double] {
        guard !words.isEmpty else { return [:] }
        return Dictionary(grouping: words, by: \.sourceLanguage)
            .mapValues { Double($0.count) / Double(words.count) }
    }

    /// The same word in the same language (spelling alone is not enough: "pan" is English and Spanish).
    public func word(matching term: String, language: String) -> Word? {
        let key = Self.normalize(term)
        guard !key.isEmpty else { return nil }
        return words.first { $0.sourceLanguage == language && Self.normalize($0.term) == key }
    }

    // MARK: Mutations

    /// Adds a word, or updates the same word in the same language if it's already there.
    @discardableResult
    public func add(term: String, translation: String, note: String, pair: LanguagePair) -> AddResult {
        let term = term.trimmingCharacters(in: .whitespacesAndNewlines)
        let translation = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existing = word(matching: term, language: pair.source),
           let idx = words.firstIndex(where: { $0.id == existing.id }) {
            if !translation.isEmpty {
                words[idx].translation = translation
                words[idx].targetLanguage = pair.target
            }
            if !note.isEmpty { words[idx].note = note }
            save()
            return .updated
        }
        words.insert(Word(term: term, translation: translation, note: note,
                          sourceLanguage: pair.source, targetLanguage: pair.target), at: 0)
        save()
        return .added
    }

    /// Records a quiz answer: schedules the next review (and marks the word learned once mastered).
    public func recordAnswer(_ id: Word.ID, correct: Bool, at now: Date = Date()) {
        guard let idx = words.firstIndex(where: { $0.id == id }) else { return }
        words[idx].recordAnswer(correct: correct, at: now)
        save()
    }

    public func toggleLearned(_ id: Word.ID) {
        guard let idx = words.firstIndex(where: { $0.id == id }) else { return }
        words[idx].setLearned(!words[idx].learned)
        save()
    }

    /// Saves an edited word; text is trimmed.
    public func update(_ word: Word) {
        guard let idx = words.firstIndex(where: { $0.id == word.id }) else { return }
        var word = word
        word.term = word.term.trimmingCharacters(in: .whitespacesAndNewlines)
        word.translation = word.translation.trimmingCharacters(in: .whitespacesAndNewlines)
        word.note = word.note.trimmingCharacters(in: .whitespacesAndNewlines)
        words[idx] = word
        save()
    }

    public func delete(_ id: Word.ID) {
        words.removeAll { $0.id == id }
        save()
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([Word].self, from: data) {
            words = decoded
        } else {
            // Never overwrite a corrupted file — keep a backup copy.
            let backup = fileURL.deletingPathExtension()
                .appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        do {
            try encoder.encode(words).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("Slova: failed to save the dictionary: \(error)")
        }
    }

    /// Case- and accent-insensitive form for comparing and searching.
    public nonisolated static func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
