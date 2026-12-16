import AppKit
import SwiftUI
import Core
import Platform
import UI

/// The composition root: creates every shared object once and hands it to the screens.
/// Nothing else in the app creates stores or services, so screens can be rendered with any data.
@MainActor
final class AppEnvironment {
    let store: WordStore
    let preferences: Preferences
    let translator: TranslationService
    let speech: SpeechService
    let interfaceLanguage: InterfaceLanguage
    /// Rendering documentation screenshots (see `DocsRenderer`).
    let isSnapshot: Bool

    init(store: WordStore, preferences: Preferences, translator: TranslationService,
         speech: SpeechService? = nil, interfaceLanguage: InterfaceLanguage, isSnapshot: Bool = false) {
        self.store = store
        self.preferences = preferences
        self.translator = translator
        self.speech = speech ?? SpeechService()
        self.interfaceLanguage = interfaceLanguage
        self.isSnapshot = isSnapshot
    }

    /// The real app: the user's dictionary and settings.
    static func live() -> AppEnvironment {
        let store = WordStore()
        return AppEnvironment(
            store: store,
            preferences: Preferences(defaultTarget: store.mostCommonTarget ?? Languages.preferred),
            translator: TranslationService(),
            interfaceLanguage: InterfaceLanguage())
    }
}

extension View {
    /// Injects the app's objects and navigation into a screen.
    @MainActor
    func environment(_ app: AppEnvironment, actions: AppActions) -> some View {
        environment(app.store)
            .environment(app.preferences)
            .environment(app.translator)
            .environment(app.interfaceLanguage)
            .environment(\.appActions, actions)
            .environment(\.speak, SpeakAction { [speech = app.speech] in speech.say($0, language: $1) })
            .environment(\.isSnapshot, app.isSnapshot)
    }
}
