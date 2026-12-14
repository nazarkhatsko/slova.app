import AppKit
import AVFoundation
import Translation

/// What Apple's on-device translator can do on this Mac.
@MainActor
final class TranslatorState: ObservableObject {
    static let shared = TranslatorState()

    /// Languages Apple Translation supports (codes), sorted by name.
    @Published private(set) var supportedLanguages: [String] = Languages.sorted(Languages.fallback)
    /// A pair the user needs to download before auto-translation works (shown as a banner).
    @Published var pendingDownload: LanguagePair?

    private var cache: [LanguagePair: LanguageAvailability.Status] = [:]
    private var frozen: LanguageAvailability.Status?

    /// Docs renderer only: pretend every pair is installed so screenshots don't depend on this Mac.
    func freeze(_ status: LanguageAvailability.Status) { frozen = status }

    func loadSupportedLanguages() async {
        guard frozen == nil else { return }
        let languages = await LanguageAvailability().supportedLanguages
        let codes = languages.map(Languages.code(for:))
        if !codes.isEmpty { supportedLanguages = Languages.sorted(codes) }
    }

    func status(for pair: LanguagePair, refresh: Bool = false) async -> LanguageAvailability.Status {
        if let frozen { return frozen }
        if !refresh, let cached = cache[pair], cached == .installed { return cached }
        let status = await LanguageAvailability().status(
            from: Locale.Language(identifier: pair.source), to: Locale.Language(identifier: pair.target))
        cache[pair] = status
        if status == .installed, pendingDownload == pair { pendingDownload = nil }
        return status
    }
}

/// Pronounces words in their own language.
@MainActor
enum Speaker {
    private static let synth = AVSpeechSynthesizer()

    static func say(_ text: String, language: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: language)
            ?? AVSpeechSynthesisVoice(language: Languages.badge(language).lowercased())
        utterance.rate = 0.45
        synth.speak(utterance)
    }
}

/// The "Add to Slova Dictionary" context-menu item (macOS Services).
final class ServiceProvider: NSObject {
    @objc func addWord(_ pboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let raw = pboard.string(forType: .string), let text = TextCleaner.clean(raw) else {
            error.pointee = L10n.Service.noSelection as NSString
            return
        }
        DispatchQueue.main.async {
            QuickAddController.shared.show(prefill: text)
        }
    }
}

enum TextCleaner {
    /// Trims whitespace and punctuation at the edges; returns nil for empty or overly long text.
    static func clean(_ raw: String) -> String? {
        let trimSet = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)
            .subtracting(CharacterSet(charactersIn: "'-"))
        let collapsed = raw.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: trimSet)
        guard !collapsed.isEmpty, collapsed.count <= 80 else { return nil }
        return collapsed
    }

    /// Whether the text looks like a word or a short phrase in any language (for clipboard prefill).
    static func looksLikeWord(_ raw: String) -> String? {
        guard let s = clean(raw), s.count <= 40, s.split(separator: " ").count <= 4 else { return nil }
        return s.unicodeScalars.contains(where: CharacterSet.letters.contains) ? s : nil
    }
}
