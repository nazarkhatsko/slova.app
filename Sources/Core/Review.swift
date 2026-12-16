import Foundation

/// Spaced repetition (Leitner boxes). A word you remember moves up a box and comes back later;
/// a word you forget drops to box 0 and comes back right away. Reaching the top box marks it learned.
public enum Review {
    /// How long a word rests in each box before it's due again.
    public static let intervals: [TimeInterval] = [0, 1, 3, 7, 16, 35].map { $0 * 86_400 }
    /// The box at which a word counts as learned.
    public static var masteredBox: Int { intervals.count - 1 }

    public static func isDue(_ word: Word, at now: Date = Date()) -> Bool {
        guard let dueAt = word.dueAt else { return true }
        return dueAt <= now
    }
}

extension Word {
    /// Whether the word can be quizzed: still being learned and has a translation.
    public var isQuizzable: Bool { !learned && !translation.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Records a quiz answer and schedules the next review.
    public mutating func recordAnswer(correct: Bool, at now: Date = Date()) {
        reviewBox = correct ? min(reviewBox + 1, Review.masteredBox) : 0
        dueAt = now.addingTimeInterval(Review.intervals[reviewBox])
        lastReviewedAt = now
        if reviewBox == Review.masteredBox { setLearned(true, at: now) }
    }
}

/// One quiz run: a shuffled deck of words, the answers so far and what to repeat.
public struct QuizSession: Sendable {
    public enum Mode: String, CaseIterable, Identifiable, Sendable {
        /// Flip a card and say whether you remembered.
        case cards
        /// Pick the translation out of four.
        case choice
        public var id: String { rawValue }
    }

    public struct Question: Identifiable, Equatable, Sendable {
        /// Unique per question: a missed word comes back as a new question.
        public let id = UUID()
        public let word: Word
        /// Translations to choose from (choice mode); empty when there aren't enough other words.
        public let options: [String]

        public var isChoice: Bool { !options.isEmpty }
    }

    public let mode: Mode
    public private(set) var questions: [Question]
    public private(set) var index = 0
    /// Words answered right the first time.
    public private(set) var remembered: [Word] = []
    /// Words missed at least once (asked again at the end).
    public private(set) var missed: [Word] = []

    /// The words to ask about, in the order to ask them.
    public static func deck(from words: [Word], now: Date = Date(), limit: Int = 20, includeNotDue: Bool = false) -> [Word] {
        let candidates = words.filter { $0.isQuizzable && (includeNotDue || Review.isDue($0, at: now)) }
        let ordered = candidates.sorted { a, b in
            switch (a.dueAt, b.dueAt) {
            case (nil, nil): return a.createdAt > b.createdAt
            case (nil, _): return true
            case (_, nil): return false
            case let (x?, y?): return x < y
            }
        }
        return Array(ordered.prefix(limit))
    }

    /// - Parameters:
    ///   - words: the deck (see `deck(from:)`); asked in random order.
    ///   - pool: every word, to borrow wrong answers from in choice mode.
    public init<G: RandomNumberGenerator>(words: [Word], pool: [Word], mode: Mode, using generator: inout G) {
        self.mode = mode
        questions = words.shuffled(using: &generator).map {
            Question(word: $0, options: mode == .choice ? Self.options(for: $0, pool: pool, using: &generator) : [])
        }
    }

    public init(words: [Word], pool: [Word], mode: Mode) {
        var generator = SystemRandomNumberGenerator()
        self.init(words: words, pool: pool, mode: mode, using: &generator)
    }

    public var current: Question? { questions.indices.contains(index) ? questions[index] : nil }
    public var isFinished: Bool { current == nil }
    /// 0…1 through the deck (missed words make it longer).
    public var progress: Double { questions.isEmpty ? 1 : Double(index) / Double(questions.count) }
    /// The share of words remembered the first time.
    public var score: Double {
        let total = remembered.count + missed.count
        return total == 0 ? 0 : Double(remembered.count) / Double(total)
    }

    /// Answers the current question and moves on. A missed word is asked once more at the end.
    /// - Returns: whether this was the word's first answer in the session (only those update its schedule).
    @discardableResult
    public mutating func answer(correct: Bool) -> Bool {
        guard let question = current else { return false }
        let word = question.word
        let first = !remembered.contains { $0.id == word.id } && !missed.contains { $0.id == word.id }
        if first {
            if correct { remembered.append(word) } else { missed.append(word) }
        }
        if !correct, !questions[(index + 1)...].contains(where: { $0.word.id == word.id }) {
            questions.append(Question(word: word, options: question.options.shuffled()))
        }
        index += 1
        return first
    }

    /// The right translation and up to three others, shuffled. Others come from words with the
    /// same translation language and never repeat the right answer.
    static func options<G: RandomNumberGenerator>(for word: Word, pool: [Word], using generator: inout G) -> [String] {
        let answer = word.translation
        let key = WordStore.normalize(answer)
        var seen: Set<String> = [key]
        var distractors: [String] = []
        let others = pool.filter { $0.id != word.id && !$0.translation.isEmpty }
        let sameLanguage = others.filter { $0.targetLanguage == word.targetLanguage }.shuffled(using: &generator)
        for other in sameLanguage where distractors.count < 3 {
            let k = WordStore.normalize(other.translation)
            if seen.insert(k).inserted { distractors.append(other.translation) }
        }
        guard distractors.count >= 2 else { return [] } // too few words to make a fair choice
        return (distractors + [answer]).shuffled(using: &generator)
    }
}

/// A repeatable random sequence (SplitMix64), for tests and screenshots.
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
