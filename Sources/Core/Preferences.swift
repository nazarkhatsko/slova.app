import Foundation
import Observation

/// The app's color theme.
public enum Appearance: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark
    public var id: String { rawValue }
}

/// User preferences, stored in UserDefaults. Every key the app writes lives here.
@MainActor
@Observable
public final class Preferences {
    public static let automatic = "auto"

    private enum Key {
        static let sourceLanguage = "sourceLanguage"
        static let targetLanguage = "targetLanguage"
        static let lastSourceLanguage = "lastSourceLanguage"
        static let appearance = "appearance"
        static let didOnboard = "didOnboard"
        static let askedAccessibility = "askedAccessibility"
        static let quizMode = "quizMode"
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// Language of new words: `automatic` (detect) or a fixed code.
    public var sourceLanguage: String { didSet { defaults.set(sourceLanguage, forKey: Key.sourceLanguage) } }
    /// Language translations are written in.
    public var targetLanguage: String { didSet { defaults.set(targetLanguage, forKey: Key.targetLanguage) } }
    /// The language of the last word added — the fallback when detection isn't sure.
    public var lastSourceLanguage: String? { didSet { defaults.set(lastSourceLanguage, forKey: Key.lastSourceLanguage) } }
    /// Light, dark or following the Mac.
    public var appearance: Appearance { didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) } }
    /// The dictionary was shown on first launch.
    public var didOnboard: Bool { didSet { defaults.set(didOnboard, forKey: Key.didOnboard) } }
    /// The Accessibility prompt was shown once.
    public var askedAccessibility: Bool { didSet { defaults.set(askedAccessibility, forKey: Key.askedAccessibility) } }

    /// The last quiz mode used.
    public var quizMode: QuizSession.Mode { didSet { defaults.set(quizMode.rawValue, forKey: Key.quizMode) } }

    /// - Parameter defaultTarget: the translation language until the user picks one (not saved until then).
    public init(defaults: UserDefaults = .standard, defaultTarget: @autoclosure () -> String = Languages.preferred) {
        self.defaults = defaults
        sourceLanguage = defaults.string(forKey: Key.sourceLanguage) ?? Self.automatic
        targetLanguage = defaults.string(forKey: Key.targetLanguage) ?? defaultTarget()
        lastSourceLanguage = defaults.string(forKey: Key.lastSourceLanguage)
        appearance = defaults.string(forKey: Key.appearance).flatMap(Appearance.init(rawValue:)) ?? .system
        didOnboard = defaults.bool(forKey: Key.didOnboard)
        askedAccessibility = defaults.bool(forKey: Key.askedAccessibility)
        quizMode = defaults.string(forKey: Key.quizMode).flatMap(QuizSession.Mode.init(rawValue:)) ?? .cards
    }

    /// The word language pinned in Settings, or nil when it's detected.
    public var fixedSourceLanguage: String? { sourceLanguage == Self.automatic ? nil : sourceLanguage }
}

// MARK: - Choosing languages

extension Preferences {
    /// The resolver for new words, given what's in the dictionary.
    public func pairResolver(store: WordStore, candidates: [String]) -> LanguagePairResolver {
        let fallback = lastSource(in: store)
        var priors = store.sourceLanguageWeights
        priors[fallback, default: 0] += 0.3
        return LanguagePairResolver(fixedSource: fixedSourceLanguage, target: targetLanguage,
                                    fallbackSource: fallback, priors: priors, candidates: candidates)
    }

    /// The pair whose language pack matters most: the fixed word language (or the usual one) → target.
    public func mainPair(store: WordStore) -> LanguagePair {
        let resolver = pairResolver(store: store, candidates: [])
        let source = fixedSourceLanguage ?? resolver.fallbackSource
        return LanguagePair(source: source, target: resolver.target(avoiding: source))
    }

    /// The language of the last word added, else the most used one, else English.
    public func lastSource(in store: WordStore) -> String {
        lastSourceLanguage ?? store.sourceLanguages.first ?? "en"
    }
}
