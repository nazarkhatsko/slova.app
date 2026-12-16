import SwiftUI
import Core

/// Navigation the screens can ask for, provided by the app (screens never know about windows).
public struct AppActions {
    public var openDictionary: @MainActor () -> Void
    public var openQuickAdd: @MainActor (_ prefill: String?) -> Void
    public var openQuiz: @MainActor () -> Void
    public var openSettings: @MainActor () -> Void

    public init(openDictionary: @escaping @MainActor () -> Void,
                openQuickAdd: @escaping @MainActor (String?) -> Void,
                openQuiz: @escaping @MainActor () -> Void,
                openSettings: @escaping @MainActor () -> Void) {
        self.openDictionary = openDictionary
        self.openQuickAdd = openQuickAdd
        self.openQuiz = openQuiz
        self.openSettings = openSettings
    }

    public static let none = AppActions(openDictionary: {}, openQuickAdd: { _ in }, openQuiz: {}, openSettings: {})
}

/// Pronounces a word: `speak(word.term, language: word.sourceLanguage)`. Like SwiftUI's `OpenURLAction`.
public struct SpeakAction {
    private let handler: @MainActor (String, String) -> Void

    public init(_ handler: @escaping @MainActor (_ text: String, _ language: String) -> Void) {
        self.handler = handler
    }

    @MainActor
    public func callAsFunction(_ text: String, language: String) { handler(text, language) }
}

extension EnvironmentValues {
    /// Navigation between the app's windows.
    @Entry public var appActions: AppActions = .none
    /// Text to speech.
    @Entry public var speak = SpeakAction { _, _ in }
    /// True while rendering documentation screenshots off-screen: views swap effects that
    /// an off-screen capture can't draw (behind-window blur) for flat equivalents.
    @Entry public var isSnapshot = false
}
