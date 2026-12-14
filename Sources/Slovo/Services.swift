import AppKit
import AVFoundation
import Translation

/// State of the on-device Apple translator (EN → UK).
@MainActor
final class TranslatorState: ObservableObject {
    static let shared = TranslatorState()

    static let source = Locale.Language(identifier: "en")
    static let target = Locale.Language(identifier: "uk")

    @Published private(set) var status: LanguageAvailability.Status?

    var isReady: Bool { status == .installed }
    var needsDownload: Bool { status == .supported }

    var isFrozen = false

    /// Docs renderer only: pin the status so screenshots don't depend on this Mac.
    func freeze(_ status: LanguageAvailability.Status) {
        self.status = status
        isFrozen = true
    }

    func refresh() async {
        guard !isFrozen else { return }
        status = await LanguageAvailability().status(from: Self.source, to: Self.target)
    }
}

/// Pronounces English words.
@MainActor
enum Speaker {
    private static let synth = AVSpeechSynthesizer()

    static func say(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.45
        synth.speak(utterance)
    }
}

/// The "Add to Slovo Dictionary" context-menu item (macOS Services).
final class ServiceProvider: NSObject {
    @objc func addWord(_ pboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let raw = pboard.string(forType: .string), let text = TextCleaner.clean(raw) else {
            error.pointee = String(localized: "Select a word to add it to the dictionary.") as NSString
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

    /// Whether the text looks like an English word or phrase (for clipboard prefill).
    static func looksLikeEnglish(_ raw: String) -> String? {
        guard let s = clean(raw), s.count <= 40, s.split(separator: " ").count <= 4 else { return nil }
        let latin = s.unicodeScalars.contains { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }
        return latin ? s : nil
    }
}
