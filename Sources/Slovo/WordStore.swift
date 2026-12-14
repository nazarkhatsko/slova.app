import Foundation
import Combine

struct Word: Identifiable, Codable, Hashable {
    var id = UUID()
    var term: String
    var translation: String
    var note: String = ""
    var createdAt = Date()
    var learned = false
    var learnedAt: Date?
}

/// Persists the dictionary to ~/Library/Application Support/Slovo/words.json
@MainActor
final class WordStore: ObservableObject {
    static let shared = WordStore()

    enum AddResult { case added, updated }

    @Published private(set) var words: [Word] = []

    let fileURL: URL

    /// Used by the docs renderer to work with demo data instead of the user's dictionary.
    static var directoryOverride: URL?

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = Self.directoryOverride ?? base.appendingPathComponent("Slovo", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("words.json")
        load()
    }

    // MARK: Queries

    var learnedCount: Int { words.lazy.filter(\.learned).count }
    var toLearnCount: Int { words.count - learnedCount }
    var progress: Double { words.isEmpty ? 0 : Double(learnedCount) / Double(words.count) }

    func word(matching term: String) -> Word? {
        let key = Self.normalize(term)
        guard !key.isEmpty else { return nil }
        return words.first { Self.normalize($0.term) == key }
    }

    // MARK: Mutations

    @discardableResult
    func add(term: String, translation: String, note: String) -> AddResult {
        let term = term.trimmingCharacters(in: .whitespacesAndNewlines)
        let translation = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let idx = words.firstIndex(where: { Self.normalize($0.term) == Self.normalize(term) }) {
            if !translation.isEmpty { words[idx].translation = translation }
            if !note.isEmpty { words[idx].note = note }
            save()
            return .updated
        }
        words.insert(Word(term: term, translation: translation, note: note), at: 0)
        save()
        return .added
    }

    func toggleLearned(_ id: Word.ID) {
        guard let idx = words.firstIndex(where: { $0.id == id }) else { return }
        words[idx].learned.toggle()
        words[idx].learnedAt = words[idx].learned ? Date() : nil
        save()
    }

    func update(_ word: Word) {
        guard let idx = words.firstIndex(where: { $0.id == word.id }) else { return }
        words[idx] = word
        save()
    }

    func delete(_ id: Word.ID) {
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
            let backup = fileURL.deletingPathExtension().appendingPathExtension("broken-\(Int(Date().timeIntervalSince1970)).json")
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
            NSLog("Slovo: failed to save the dictionary: \(error)")
        }
    }

    static func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
