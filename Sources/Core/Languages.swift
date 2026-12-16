import Foundation
import NaturalLanguage

/// A direction of translation, e.g. Spanish → Ukrainian. Languages are BCP-47 codes ("es", "uk", "zh-Hans").
public struct LanguagePair: Hashable, Codable, Sendable {
    public var source: String
    public var target: String

    public init(source: String, target: String) {
        self.source = source
        self.target = target
    }

    public var swapped: LanguagePair { LanguagePair(source: target, target: source) }
}

/// Language codes, names and badges.
public enum Languages {
    /// Shown until the list of languages supported by Apple Translation has loaded.
    public static let fallback = ["en", "uk", "es", "de", "fr", "it", "pt", "pl", "nl", "tr", "ja", "ko", "zh-Hans", "ar"]

    /// The locale of the interface, so language names follow the app's language ("Spanish" / "Іспанська").
    public static var interfaceLocale: Locale {
        Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    }

    /// Language name in the interface language, capitalized ("Іспанська", not "іспанська").
    public static func name(_ code: String, locale: Locale = interfaceLocale) -> String {
        capitalized(locale.localizedString(forIdentifier: code) ?? code, locale: locale)
    }

    /// The language's name in itself ("Українська", "Español") — used for the interface-language picker.
    public static func nativeName(_ code: String) -> String {
        let locale = Locale(identifier: code)
        return capitalized(locale.localizedString(forIdentifier: code) ?? code, locale: locale)
    }

    /// Short badge text, e.g. "ES", "UK", "ZH".
    public static func badge(_ code: String) -> String {
        String(code.split(separator: "-").first ?? Substring(code)).uppercased()
    }

    /// Normalizes any language identifier to the short form Slova stores ("en-US" → "en", "zh-Hans" stays).
    public static func code(for language: Locale.Language) -> String {
        let id = language.minimalIdentifier
        if id.hasPrefix("zh") { return language.maximalIdentifier.contains("Hant") ? "zh-Hant" : "zh-Hans" }
        return language.languageCode?.identifier ?? id
    }

    public static func code(for identifier: String) -> String {
        code(for: Locale.Language(identifier: identifier))
    }

    /// The user's languages in order of preference, as short codes (follows the interface override).
    public static var preferredCodes: [String] {
        Locale.preferredLanguages.map(code(for:))
    }

    /// The user's own language.
    public static var preferred: String { preferredCodes.first ?? "en" }

    /// Sorted for pickers: by name in the interface language.
    public static func sorted(_ codes: [String], locale: Locale = interfaceLocale) -> [String] {
        let names = Dictionary(uniqueKeysWithValues: Set(codes).map { ($0, name($0, locale: locale)) })
        return names.keys.sorted { names[$0]!.compare(names[$1]!, locale: locale) == .orderedAscending }
    }

    private static func capitalized(_ raw: String, locale: Locale) -> String {
        raw.prefix(1).uppercased(with: locale) + raw.dropFirst()
    }
}

/// Guesses the language of a word or phrase.
public enum LanguageDetector {
    /// - Parameters:
    ///   - candidates: languages to choose from (those Apple Translation supports).
    ///   - priors: how likely each language is for this user, 0…1+ (share in the dictionary, last language used).
    /// A confident guess always wins; the priors only settle ambiguous words like "pan" or "mariposa".
    public static func detect(_ text: String, candidates: [String], priors: [String: Double]) -> String? {
        let recognizer = NLLanguageRecognizer()
        let allowed = Set(candidates)
        if !allowed.isEmpty { recognizer.languageConstraints = allowed.map { NLLanguage(rawValue: $0) } }
        recognizer.processString(text)

        var scores: [String: Double] = [:]
        for (language, p) in recognizer.languageHypotheses(withMaximum: 6) {
            scores[Languages.code(for: language.rawValue), default: 0] += p
        }
        if let (best, p) = scores.max(by: { $0.value < $1.value }), p >= 0.5 { return best }

        for (code, prior) in priors where allowed.isEmpty || allowed.contains(code) {
            scores[code, default: 0] += 0.3 * prior
        }
        return scores.max(by: { $0.value < $1.value })?.key
    }
}

/// Picks the language pair for a new word from the user's settings and history.
public struct LanguagePairResolver: Sendable {
    /// The word language pinned in Settings, or nil to detect it.
    public var fixedSource: String?
    /// The translation language from Settings.
    public var target: String
    /// Used when detection can't decide: the language of the last word added.
    public var fallbackSource: String
    /// How likely each language is for this user (see `LanguageDetector`).
    public var priors: [String: Double]
    /// Languages detection may choose from.
    public var candidates: [String]
    /// The user's own languages, most preferred first.
    public var preferredLanguages: [String]

    public init(fixedSource: String?, target: String, fallbackSource: String, priors: [String: Double] = [:],
                candidates: [String] = [], preferredLanguages: [String] = Languages.preferredCodes) {
        self.fixedSource = fixedSource
        self.target = target
        self.fallbackSource = fallbackSource
        self.priors = priors
        self.candidates = candidates
        self.preferredLanguages = preferredLanguages
    }

    /// The pair for `term`, and whether its language was detected rather than fixed.
    public func resolve(_ term: String) -> (pair: LanguagePair, detected: Bool) {
        if let fixedSource {
            return (LanguagePair(source: fixedSource, target: target(avoiding: fixedSource)), false)
        }
        let text = term.trimmingCharacters(in: .whitespacesAndNewlines)
        let source = LanguageDetector.detect(text.isEmpty ? " " : text, candidates: candidates, priors: priors)
            ?? fallbackSource
        return (LanguagePair(source: source, target: target(avoiding: source)), !text.isEmpty)
    }

    /// The translation language, but never the same as the word's language.
    public func target(avoiding source: String) -> String {
        if target != source { return target }
        return preferredLanguages.first { $0 != source } ?? (source == "en" ? "uk" : "en")
    }
}
