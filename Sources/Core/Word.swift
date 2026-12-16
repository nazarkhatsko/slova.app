import Foundation

/// One dictionary entry.
public struct Word: Identifiable, Codable, Hashable, Sendable {
    public var id = UUID()
    public var term: String
    public var translation: String
    public var note: String = ""
    /// Language of `term` (BCP-47 code, e.g. "en", "es").
    public var sourceLanguage: String = "en"
    /// Language of `translation`.
    public var targetLanguage: String = "uk"
    public var createdAt = Date()
    public var learned = false
    public var learnedAt: Date?
    /// Spaced repetition: the Leitner box (0 = new or forgotten, `Review.masteredBox` = mastered).
    public var reviewBox = 0
    /// When the word is next due in a quiz; nil = never reviewed (due now).
    public var dueAt: Date?
    public var lastReviewedAt: Date?

    public var pair: LanguagePair { LanguagePair(source: sourceLanguage, target: targetLanguage) }

    public init(term: String, translation: String, note: String = "",
                sourceLanguage: String = "en", targetLanguage: String = "uk",
                createdAt: Date = Date(), learned: Bool = false, learnedAt: Date? = nil) {
        self.term = term
        self.translation = translation
        self.note = note
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.createdAt = createdAt
        self.learned = learned
        self.learnedAt = learnedAt
    }

    /// Tolerant decoding: dictionaries saved by Slova 1.0 have no language fields (they were EN → UK).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        term = try c.decode(String.self, forKey: .term)
        translation = try c.decodeIfPresent(String.self, forKey: .translation) ?? ""
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        sourceLanguage = try c.decodeIfPresent(String.self, forKey: .sourceLanguage) ?? "en"
        targetLanguage = try c.decodeIfPresent(String.self, forKey: .targetLanguage) ?? "uk"
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        learned = try c.decodeIfPresent(Bool.self, forKey: .learned) ?? false
        learnedAt = try c.decodeIfPresent(Date.self, forKey: .learnedAt)
        reviewBox = try c.decodeIfPresent(Int.self, forKey: .reviewBox) ?? 0
        dueAt = try c.decodeIfPresent(Date.self, forKey: .dueAt)
        lastReviewedAt = try c.decodeIfPresent(Date.self, forKey: .lastReviewedAt)
    }

    /// Marks the word learned (or not) and stamps the time.
    /// Moving a learned word back to "learning" restarts its reviews.
    public mutating func setLearned(_ learned: Bool, at date: Date = Date()) {
        if self.learned, !learned {
            reviewBox = 0
            dueAt = nil
        }
        self.learned = learned
        learnedAt = learned ? date : nil
    }
}

/// The dictionary tabs: words to learn, learned words, all.
public enum WordFilter: String, CaseIterable, Identifiable, Sendable {
    case toLearn, learned, all
    public var id: String { rawValue }

    public func includes(_ word: Word) -> Bool {
        switch self {
        case .toLearn: !word.learned
        case .learned: word.learned
        case .all: true
        }
    }

    /// Newest first; learned words by when they were learned; "all" puts words to learn first.
    public func areInOrder(_ a: Word, _ b: Word) -> Bool {
        if self == .all, a.learned != b.learned { return !a.learned }
        if self == .learned { return (a.learnedAt ?? .distantPast) > (b.learnedAt ?? .distantPast) }
        return a.createdAt > b.createdAt
    }
}
