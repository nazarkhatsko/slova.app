import AppKit
import NaturalLanguage
import Translation

/// A direction of translation, e.g. Spanish → Ukrainian. Languages are BCP-47 codes ("es", "uk", "zh-Hans").
struct LanguagePair: Hashable, Codable {
    var source: String
    var target: String

    var configuration: TranslationSession.Configuration {
        .init(source: Locale.Language(identifier: source), target: Locale.Language(identifier: target))
    }
}

enum Languages {
    /// Shown until the list of languages supported by Apple Translation has loaded.
    static let fallback = ["en", "uk", "es", "de", "fr", "it", "pt", "pl", "nl", "tr", "ja", "ko", "zh-Hans", "ar"]

    /// The locale of the interface, so language names follow the app's language ("Spanish" / "Іспанська").
    static var interfaceLocale: Locale {
        Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    }

    /// Language name in the interface language, capitalized ("Іспанська", not "іспанська").
    static func name(_ code: String) -> String {
        let locale = interfaceLocale
        let raw = locale.localizedString(forIdentifier: code) ?? code
        return raw.prefix(1).uppercased(with: locale) + raw.dropFirst()
    }

    /// The language's name in itself ("Українська", "Español") — used for the interface-language picker.
    static func nativeName(_ code: String) -> String {
        let locale = Locale(identifier: code)
        let raw = locale.localizedString(forIdentifier: code) ?? code
        return raw.prefix(1).uppercased(with: locale) + raw.dropFirst()
    }

    /// Short badge text, e.g. "ES", "UK", "ZH".
    static func badge(_ code: String) -> String {
        String(code.split(separator: "-").first ?? Substring(code)).uppercased()
    }

    /// Normalizes any language identifier to the short form Slova stores ("en-US" → "en", "zh-Hans" stays).
    static func code(for language: Locale.Language) -> String {
        let id = language.minimalIdentifier
        if id.hasPrefix("zh") { return language.maximalIdentifier.contains("Hant") ? "zh-Hant" : "zh-Hans" }
        return language.languageCode?.identifier ?? id
    }

    /// The user's own language: the first preferred language of this app (follows the interface override).
    static var preferred: String {
        Locale.preferredLanguages.first.map { code(for: Locale.Language(identifier: $0)) } ?? "en"
    }

    /// Sorted for pickers: by name in the interface language.
    static func sorted(_ codes: [String]) -> [String] {
        let locale = interfaceLocale
        return Array(Set(codes)).sorted { name($0).compare(name($1), locale: locale) == .orderedAscending }
    }
}

/// Guesses the language of a word or phrase.
enum LanguageDetector {
    /// - Parameters:
    ///   - candidates: languages to choose from (those Apple Translation supports).
    ///   - priors: how likely each language is for this user, 0…1+ (share in the dictionary, last language used).
    /// A confident guess always wins; the priors only settle ambiguous words like "pan" or "mariposa".
    static func detect(_ text: String, candidates: [String], priors: [String: Double]) -> String? {
        let recognizer = NLLanguageRecognizer()
        let allowed = Set(candidates)
        if !allowed.isEmpty { recognizer.languageConstraints = allowed.map { NLLanguage(rawValue: $0) } }
        recognizer.processString(text)

        var scores: [String: Double] = [:]
        for (language, p) in recognizer.languageHypotheses(withMaximum: 6) {
            scores[Languages.code(for: Locale.Language(identifier: language.rawValue)), default: 0] += p
        }
        if let (best, p) = scores.max(by: { $0.value < $1.value }), p >= 0.5 { return best }

        for (code, prior) in priors where allowed.isEmpty || allowed.contains(code) {
            scores[code, default: 0] += 0.3 * prior
        }
        return scores.max(by: { $0.value < $1.value })?.key
    }
}

/// User preferences, stored in UserDefaults.
@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    static let automatic = "auto"

    /// The docs renderer swaps in throw-away defaults so screenshots never touch the user's settings.
    static var defaultsOverride: UserDefaults?
    private let defaults = AppSettings.defaultsOverride ?? .standard

    /// Language of new words: `automatic` (detect) or a fixed code.
    @Published var sourceLanguage: String { didSet { defaults.set(sourceLanguage, forKey: "sourceLanguage") } }
    /// Language translations are written in.
    @Published var targetLanguage: String { didSet { defaults.set(targetLanguage, forKey: "targetLanguage") } }
    /// The language of the last word added — the fallback when detection isn't sure.
    var lastSourceLanguage: String {
        get { defaults.string(forKey: "lastSourceLanguage") ?? WordStore.shared.sourceLanguages.first ?? "en" }
        set { defaults.set(newValue, forKey: "lastSourceLanguage") }
    }

    /// Light, dark or following the Mac.
    @Published var appearance: Appearance {
        didSet {
            defaults.set(appearance.rawValue, forKey: "appearance")
            applyAppearance()
        }
    }

    private init() {
        sourceLanguage = defaults.string(forKey: "sourceLanguage") ?? Self.automatic
        targetLanguage = defaults.string(forKey: "targetLanguage") ?? Self.defaultTarget()
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system
    }

    /// Applies the chosen appearance to every window of the app.
    func applyAppearance() {
        guard !DocsRenderer.isRendering else { return }
        NSApp.appearance = appearance.nsAppearance
    }

    /// Until the user picks one: the language their dictionary is translated into, else their own language.
    private static func defaultTarget() -> String {
        let targets = WordStore.shared.words.map(\.targetLanguage)
        let common = Dictionary(grouping: targets, by: { $0 }).max { $0.value.count < $1.value.count }?.key
        return common ?? Languages.preferred
    }

    // MARK: Interface language

    /// Interface languages that ship with the app (one per .lproj folder).
    var interfaceLanguages: [String] {
        // `localizations` can list a language twice (Info.plist + .lproj folders).
        Array(Set(Bundle.main.localizations).subtracting(["Base"])).sorted()
    }

    /// nil = follow the system.
    var interfaceLanguageOverride: String? {
        if AppSettings.defaultsOverride != nil { return nil } // docs: show "Automatic"
        return (defaults.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?["AppleLanguages"] as? [String])?.first
    }

    /// The language the interface is shown in right now.
    var currentInterfaceLanguage: String { Bundle.main.preferredLocalizations.first ?? "en" }

    func setInterfaceLanguage(_ code: String?) {
        if let code {
            defaults.set([code], forKey: "AppleLanguages")
        } else {
            defaults.removeObject(forKey: "AppleLanguages")
        }
    }

    /// Relaunches Slova so a new interface language takes effect.
    func relaunch() {
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "sleep 0.6; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? relaunch.run()
        NSApp.terminate(nil)
    }

    // MARK: Choosing a pair for a new word

    /// Picks the language pair for `term`: the fixed source language, or a detected one.
    func pair(for term: String, candidates: [String], priors: [String: Double]) -> (pair: LanguagePair, detected: Bool) {
        var source = sourceLanguage
        var detected = false
        if source == Self.automatic {
            detected = true
            source = LanguageDetector.detect(term, candidates: candidates, priors: priors) ?? lastSourceLanguage
        }
        return (LanguagePair(source: source, target: target(avoiding: source)), detected)
    }

    /// The translation language, but never the same as the word's language.
    func target(avoiding source: String) -> String {
        if targetLanguage != source { return targetLanguage }
        let alternative = Locale.preferredLanguages
            .map { Languages.code(for: Locale.Language(identifier: $0)) }
            .first { $0 != source }
        return alternative ?? (source == "en" ? "uk" : "en")
    }
}

/// The app's color theme.
enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: L10n.Settings.appearanceSystem
        case .light: L10n.Settings.appearanceLight
        case .dark: L10n.Settings.appearanceDark
        }
    }

    var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    /// nil follows the system.
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
