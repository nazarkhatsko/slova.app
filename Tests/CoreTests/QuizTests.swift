import Foundation
import Testing
@testable import Core

private func word(_ term: String, _ translation: String, target: String = "uk", daysAgo: Double = 0) -> Word {
    Word(term: term, translation: translation, targetLanguage: target, createdAt: Date().addingTimeInterval(-daysAgo * 86_400))
}

@Suite struct ReviewTests {
    @Test func rememberingMovesUpAndForgettingResets() {
        let now = Date()
        var w = word("thrive", "процвітати")
        w.recordAnswer(correct: true, at: now)
        #expect(w.reviewBox == 1)
        #expect(w.dueAt == now.addingTimeInterval(86_400))
        #expect(!Review.isDue(w, at: now))

        w.recordAnswer(correct: false, at: now)
        #expect(w.reviewBox == 0)
        #expect(Review.isDue(w, at: now))
    }

    @Test func masteringMarksTheWordLearned() {
        var w = word("candid", "відвертий")
        for _ in 0..<Review.masteredBox { w.recordAnswer(correct: true) }
        #expect(w.learned)
        #expect(!w.isQuizzable)

        // Moving it back to learning restarts the reviews.
        w.setLearned(false)
        #expect(w.reviewBox == 0)
        #expect(w.dueAt == nil)
    }

    @Test func wordsWithoutATranslationAreNotQuizzed() {
        #expect(!word("nuance", "").isQuizzable)
    }
}

@Suite struct QuizSessionTests {
    @Test func deckTakesDueWordsNewOnesFirst() {
        let now = Date()
        var later = word("later", "пізніше")
        later.recordAnswer(correct: true, at: now)        // due tomorrow
        var overdue = word("overdue", "прострочене")
        overdue.dueAt = now.addingTimeInterval(-3_600)
        let fresh = word("fresh", "свіже")
        var learned = word("learned", "вивчене")
        learned.setLearned(true)

        let deck = QuizSession.deck(from: [later, overdue, fresh, learned], now: now)
        #expect(deck.map(\.term) == ["fresh", "overdue"])
        #expect(QuizSession.deck(from: [later], now: now, includeNotDue: true).map(\.term) == ["later"])
    }

    @Test func missedWordsComeBackOnceAndCountOnce() {
        var rng = SeededRandom(seed: 1)
        let words = [word("a", "а"), word("b", "б")]
        var session = QuizSession(words: words, pool: words, mode: .cards, using: &rng)
        let first = session.current!.word

        let firstAnswer = session.answer(correct: false)
        #expect(firstAnswer)                         // first answer: schedules the word
        #expect(session.questions.count == 3)        // asked again at the end
        session.answer(correct: true)
        let repeatAnswer = session.answer(correct: true)
        #expect(!repeatAnswer)                       // the repeat doesn't count again
        #expect(session.isFinished)
        #expect(session.missed.map(\.id) == [first.id])
        #expect(session.remembered.count == 1)
        #expect(session.score == 0.5)
    }

    @Test func choicesHoldTheAnswerAndThreeOthersOfTheSameLanguage() {
        var rng = SeededRandom(seed: 7)
        let pool = [word("a", "кіт"), word("b", "пес"), word("c", "Кіт"), word("d", "миша"),
                    word("e", "птах"), word("f", "gato", target: "es")]
        let options = QuizSession.options(for: pool[0], pool: pool, using: &rng)
        #expect(options.count == 4)
        #expect(options.contains("кіт"))
        #expect(!options.contains("Кіт"))   // never a second copy of the right answer
        #expect(!options.contains("gato"))  // other translation language
    }

    @Test func tooFewWordsFallBackToCards() {
        var rng = SeededRandom(seed: 3)
        let pool = [word("a", "кіт"), word("b", "пес")]
        let session = QuizSession(words: pool, pool: pool, mode: .choice, using: &rng)
        #expect(session.questions.allSatisfy { !$0.isChoice })
    }
}
