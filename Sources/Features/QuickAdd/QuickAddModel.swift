import Foundation
import Observation
import Core
import Platform
import Translation

/// State and logic of the quick-add panel: the word, its languages and the auto-translation.
@MainActor
@Observable
public final class QuickAddModel {
    public enum Outcome: Equatable { case none, added, updated }

    public var term = ""
    public private(set) var translation = ""
    public var note = ""
    /// The user typed the translation: auto-translation stops.
    public private(set) var translationEdited = false
    /// The translation came from Apple Translation (shows a sparkle).
    public private(set) var translationIsAuto = false
    public private(set) var isTranslating = false
    public private(set) var outcome: Outcome = .none
    /// Bumped every time the panel opens: the view focuses the word field.
    public private(set) var focusToken = 0

    /// Languages of this word and its translation.
    public private(set) var pair = LanguagePair(source: "en", target: "uk")
    /// The word language was guessed (shows an "auto" tag).
    public private(set) var sourceDetected = false
    /// The user chose the languages for this word by hand: stop detecting.
    public private(set) var pairLocked = false
    /// Whether Apple Translation can translate `pair` on this Mac.
    public private(set) var pairStatus: LanguageAvailability.Status?
    /// Set to start (or restart) a translation; the view runs it with `.translationTask`.
    public private(set) var configuration: TranslationSession.Configuration?
    /// A language menu is open (the panel must not hide when it takes focus).
    public var isChoosingLanguage = false

    @ObservationIgnored private var debounce: Task<Void, Never>?
    @ObservationIgnored public let store: WordStore
    @ObservationIgnored public let preferences: Preferences
    @ObservationIgnored public let translator: TranslationService

    public init(store: WordStore, preferences: Preferences, translator: TranslationService) {
        self.store = store
        self.preferences = preferences
        self.translator = translator
    }

    public var trimmedTerm: String { term.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// The same word already in the dictionary.
    public var existing: Word? { store.word(matching: trimmedTerm, language: pair.source) }

    // MARK: Lifecycle

    /// Resets the panel for a new word.
    public func prepare(term: String) {
        debounce?.cancel()
        self.term = term
        translation = ""
        note = ""
        translationEdited = false
        translationIsAuto = false
        isTranslating = false
        outcome = .none
        pairLocked = false
        pairStatus = nil
        detectPair()
    }

    /// The panel became visible.
    public func activate() {
        focusToken &+= 1
        Task { await translator.loadSupportedLanguages() }
        scheduleTranslation(immediate: true)
    }

    // MARK: Languages

    /// Picks the languages for the current word from Settings (fixed or detected).
    public func detectPair() {
        guard !pairLocked else { return }
        let result = resolver.resolve(trimmedTerm)
        if result.pair != pair { pair = result.pair }
        sourceDetected = result.detected
    }

    public func setSource(_ code: String) {
        pairLocked = true
        sourceDetected = false
        pair = LanguagePair(source: code, target: code == pair.target ? resolver.target(avoiding: code) : pair.target)
    }

    public func setTarget(_ code: String) {
        pairLocked = true
        if code == pair.source {
            // Picking the word's own language as the target swaps the pair.
            sourceDetected = false
            pair = pair.swapped
        } else {
            pair.target = code
        }
    }

    public func swap() {
        pairLocked = true
        sourceDetected = false
        pair = pair.swapped
        if translationIsAuto || !translationEdited {
            translation = ""
            translationIsAuto = false
        }
    }

    public func detectAgain() {
        pairLocked = false
        detectPair()
    }

    private var resolver: LanguagePairResolver {
        preferences.pairResolver(store: store, candidates: translator.supportedLanguages)
    }

    // MARK: Translation

    /// The user edited the translation field.
    public func setTranslation(_ text: String) {
        translation = text
        translationEdited = !text.isEmpty
        translationIsAuto = false
    }

    /// Shows a translation from Apple Translation (marked with a sparkle; typing replaces it).
    public func setAutoTranslation(_ text: String) {
        translation = text
        translationEdited = false
        translationIsAuto = true
    }

    /// Translates the word after a short pause in typing (or right away).
    /// - Parameter redetect: detect the word's language first (off when the pair itself changed).
    public func scheduleTranslation(immediate: Bool = false, redetect: Bool = true) {
        debounce?.cancel()
        guard !trimmedTerm.isEmpty else {
            if !translationEdited { translation = "" }
            translationIsAuto = false
            sourceDetected = false
            pairStatus = nil
            return
        }
        debounce = Task { @MainActor in
            if !immediate { try? await Task.sleep(for: .milliseconds(300)) }
            guard !Task.isCancelled else { return }
            if redetect { detectPair() } // may change the pair → the view schedules again for the new pair
            guard !translationEdited else { return }

            // The word already exists — show its saved translation.
            if let existing, !existing.translation.isEmpty, existing.targetLanguage == pair.target {
                translation = existing.translation
                translationIsAuto = false
                return
            }
            let pair = self.pair
            let status = await translator.status(for: pair)
            guard !Task.isCancelled, pair == self.pair else { return }
            pairStatus = status
            guard status == .installed else {
                if translationIsAuto { translation = ""; translationIsAuto = false }
                return
            }
            let next = pair.configuration
            if configuration?.source == next.source, configuration?.target == next.target {
                configuration?.invalidate()
            } else {
                configuration = next
            }
        }
    }

    /// Runs inside `.translationTask` with a session for `pair`.
    public func translate(with session: TranslationSession) async {
        let text = trimmedTerm
        let pair = self.pair
        guard !text.isEmpty, !translationEdited else { return }
        isTranslating = true
        defer { isTranslating = false }
        do {
            let response = try await session.translate(text)
            if text == trimmedTerm, pair == self.pair, !translationEdited {
                setAutoTranslation(response.targetText)
            }
        } catch {
            NSLog("Slova: translation failed: \(error)")
        }
    }

    /// Asks for the language pack of the current pair (the dictionary shows the download banner).
    public func requestPackDownload() {
        translator.pendingDownload = pair
    }

    // MARK: Saving

    /// Saves the word. Returns false if there is nothing to save.
    @discardableResult
    public func save() -> Bool {
        guard !trimmedTerm.isEmpty, outcome == .none else { return false }
        let result = store.add(term: trimmedTerm, translation: translation, note: note, pair: pair)
        preferences.lastSourceLanguage = pair.source
        outcome = result == .added ? .added : .updated
        return true
    }
}
