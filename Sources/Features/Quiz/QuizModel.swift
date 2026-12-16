import Foundation
import Observation
import Core

/// State of the quiz window: choosing a mode, answering cards, seeing the results.
@MainActor
@Observable
public final class QuizModel {
    public enum Phase: Equatable { case start, question, results }

    public private(set) var session: QuizSession?
    /// Cards mode: the translation is showing.
    public private(set) var revealed = false
    /// Choice mode: the option the user picked for the current question.
    public private(set) var picked: String?

    @ObservationIgnored public let store: WordStore
    @ObservationIgnored public let preferences: Preferences
    /// Choice mode moves on by itself after a right answer; nil waits for "Next" (screenshots).
    @ObservationIgnored public var autoAdvance: Duration? = .milliseconds(700)
    @ObservationIgnored private var random: SeededRandom
    @ObservationIgnored private var advanceTask: Task<Void, Never>?

    /// - Parameter seed: makes the order of cards and options repeatable (screenshots).
    public init(store: WordStore, preferences: Preferences, seed: UInt64? = nil) {
        self.store = store
        self.preferences = preferences
        random = SeededRandom(seed: seed ?? .random(in: .min ... .max))
    }

    public var phase: Phase {
        guard let session else { return .start }
        return session.isFinished ? .results : .question
    }

    public var mode: QuizSession.Mode {
        get { preferences.quizMode }
        set { preferences.quizMode = newValue }
    }

    public var current: QuizSession.Question? { session?.current }

    /// Choice mode: whether the picked option is right.
    public var pickedCorrectly: Bool? { picked.map { $0 == current?.word.translation } }

    // MARK: Flow

    /// Starts a session with the words due now (or every word being learned).
    public func start(includeNotDue: Bool = false) {
        let deck = QuizSession.deck(from: store.words, includeNotDue: includeNotDue)
        begin(with: deck)
    }

    /// Starts again with the words missed in the last session.
    public func repeatMissed() {
        guard let missed = session?.missed else { return }
        let ids = Set(missed.map(\.id))
        begin(with: store.words.filter { ids.contains($0.id) })
    }

    /// Back to the start screen.
    public func finish() {
        advanceTask?.cancel()
        session = nil
        revealed = false
        picked = nil
    }

    private func begin(with words: [Word]) {
        guard !words.isEmpty else { return }
        advanceTask?.cancel()
        session = QuizSession(words: words, pool: store.words, mode: mode, using: &random)
        revealed = false
        picked = nil
    }

    // MARK: Answers

    /// Cards mode: flip the card.
    public func reveal() {
        guard phase == .question, current?.isChoice == false else { return }
        revealed = true
    }

    /// Cards mode: the user says whether they remembered.
    public func answer(remembered: Bool) {
        guard revealed else { return }
        commit(correct: remembered)
    }

    /// Choice mode: pick an option. A right answer moves on by itself; a wrong one waits for `next()`.
    public func pick(_ option: String) {
        guard picked == nil, let question = current, question.isChoice else { return }
        picked = option
        if option == question.word.translation, let autoAdvance {
            advanceTask = Task { [weak self] in
                try? await Task.sleep(for: autoAdvance)
                guard !Task.isCancelled else { return }
                self?.next()
            }
        }
    }

    /// Choice mode: move on after seeing the feedback.
    public func next() {
        guard let correct = pickedCorrectly else { return }
        advanceTask?.cancel()
        commit(correct: correct)
    }

    private func commit(correct: Bool) {
        guard var session, let question = session.current else { return }
        if session.answer(correct: correct) {
            store.recordAnswer(question.word.id, correct: correct)
        }
        self.session = session
        revealed = false
        picked = nil
    }
}
