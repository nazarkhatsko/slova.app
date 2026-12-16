import AVFoundation
import Core

/// Pronounces words in their own language.
@MainActor
public final class SpeechService {
    private let synth = AVSpeechSynthesizer()

    public init() {}

    public func say(_ text: String, language: String) {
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
