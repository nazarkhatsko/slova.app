<sub>[← Slova](../../README.md) · [Guide](guide.md) · [Install](install.md) · [Troubleshooting](troubleshooting.md) · **Development** · [Українська](../uk/development.md)</sub>

# 🛠 Development

## Build from source

You need Xcode Command Line Tools: `xcode-select --install`.

```bash
git clone https://github.com/nazarkhatsko/slova.app.git
cd slova.app
make install
```

| Command | What it does |
|---|---|
| `make install` | Build, install into `~/Applications` and launch |
| `make build` | Build `build/Slova.app` |
| `make run` | Build and run from `build/` |
| `make test` | Run the unit tests |
| `make package` | Release ZIP + DMG in `build/dist/` |
| `make screenshots` | Re-render the documentation images (demo data) |
| `make strings` | Regenerate the English strings template and check every translation |
| `make uninstall` | Remove the app (your dictionary is kept) |
| `make clean` | Delete build caches. Run it after moving the project folder |

Environment variables: `CONFIG=debug`, `VERSION=1.2.0`, `ARCHS="arm64 x86_64"`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

## Releases

- **CI:** [`ci.yml`](../../.github/workflows/ci.yml) builds every push to `main` and every pull request, and checks the translations.
- **Release:** [`release.yml`](../../.github/workflows/release.yml) runs when a `v*` tag is pushed or a release is published. It builds a universal app and attaches `Slova.dmg`, `Slova-<version>.dmg`, `Slova-<version>.zip` and `SHA256SUMS.txt`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

The download link and the one-line installer always point to the newest release.

## 🌐 Translating Slova

Every string lives under a stable key in [`Strings.swift`](../../Sources/UI/Strings.swift); the English text is the default. To add an interface language, for example Spanish:

1. Copy `Resources/en.lproj` to `Resources/es.lproj`.
2. Translate the values in `Localizable.strings`, `Localizable.stringsdict` (plurals) and `ServicesMenu.strings`. Keep `%@` and `%lld` as they are.
3. Add `es` to `CFBundleLocalizations` in [`Resources/Info.plist`](../../Resources/Info.plist).
4. Run `make strings`. It lists any missing keys or broken placeholders. CI runs the same check.

The new language appears in Settings → *App language* automatically.

## Architecture

Slova is a Swift package split into layers. Each module depends only on the layers above it, so the model knows nothing about AppKit and a screen knows nothing about windows.

```
Core ─────────────┐
  ├── Platform    │
  └── UI          │
        └── Features/QuickAdd · Dictionary · Quiz · Settings
              └── Slova (the app)
```

| Module | Path | What's inside |
|---|---|---|
| `Core` | `Sources/Core` | `Word`, `WordStore` (JSON persistence), `Preferences` (every UserDefaults key), language codes and names, `LanguageDetector`, `LanguagePairResolver`, `Review` and `QuizSession` (spaced repetition), `TextCleaner`, `LegacyMigration`. Foundation only, covered by unit tests. |
| `Platform` | `Sources/Platform` | macOS services: `TranslationService` (Apple Translation), `SpeechService`, `SelectionReader` (Accessibility + ⌘C), `HotKeyCenter` (Carbon), `LoginItem`, `InterfaceLanguage`. |
| `UI` | `Sources/UI` | The design system (`Palette`, glass, buttons, `LanguageMenu`), every string (`L10n`) and environment values: `appActions`, `speak`, `isSnapshot`. No app state. |
| `QuickAddFeature` | `Sources/Features/QuickAdd` | The quick-add card: `QuickAddModel` (detection, translation, saving) and `QuickAddView`. |
| `DictionaryFeature` | `Sources/Features/Dictionary` | The dictionary window, word rows, the edit sheet. |
| `QuizFeature` | `Sources/Features/Quiz` | The quiz section of the main window: `QuizModel` and `QuizView`. The scheduling itself (`Review`, `QuizSession`) lives in `Core`. |
| `SettingsFeature` | `Sources/Features/Settings` | The Settings form. |
| `Slova` | `Sources/Slova` | The app: `AppEnvironment` (composition root), `MainView` (the dictionary and the quiz in one window), `WindowRouter` and window controllers, menus, hotkeys, the Services item, `DocsRenderer`. |

**How the pieces meet**

- **One composition root.** `AppEnvironment.live()` creates the store, preferences and services once. Nothing else creates them, so there are no singletons for app state.
- **Dependency injection through the SwiftUI environment.** Observable objects (`@Observable`) are injected with `.environment(_:)`; screens read them with `@Environment(WordStore.self)`.
- **Navigation as actions.** Screens call `appActions.openDictionary()` and never touch windows; `WindowRouter` decides what that means.
- **Logic in models, not views.** `QuickAddModel` owns detection, translation and saving; `WordStore.words(filter:language:query:)` owns filtering and sorting.
- **Screenshots use the same code.** `DocsRenderer` builds its own `AppEnvironment` with demo words, scratch defaults and every language pack "installed", and sets `isSnapshot`, so the user's data is never read.

Run the tests with `make test` (or `swift test`).
