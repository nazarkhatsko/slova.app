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

Every string lives under a stable key in [`Strings.swift`](../../Sources/Slova/Strings.swift); the English text is the default. To add an interface language, for example Spanish:

1. Copy `Resources/en.lproj` to `Resources/es.lproj`.
2. Translate the values in `Localizable.strings`, `Localizable.stringsdict` (plurals) and `ServicesMenu.strings`. Keep `%@` and `%lld` as they are.
3. Add `es` to `CFBundleLocalizations` in [`Resources/Info.plist`](../../Resources/Info.plist).
4. Run `make strings`. It lists any missing keys or broken placeholders. CI runs the same check.

The new language appears in Settings → *App language* automatically.

## Project layout

| Path | Purpose |
|---|---|
| `Sources/Slova/AppDelegate.swift` | Menu-bar item, hotkeys, context-menu service |
| `Sources/Slova/QuickAdd.swift` | Floating quick-add panel and auto-translation |
| `Sources/Slova/Dictionary.swift` | Dictionary window with the checklist |
| `Sources/Slova/Settings.swift` | Settings window |
| `Sources/Slova/Languages.swift` | Language pairs, names, detection, preferences |
| `Sources/Slova/Strings.swift` | Every user-facing string, by key (`L10n`) |
| `Sources/Slova/SelectionReader.swift` | Reads the selected text from other apps |
| `Sources/Slova/WordStore.swift` | Model and persistence |
| `Sources/Slova/Services.swift` | Translator availability, speech, Services handler |
| `Sources/Slova/Migration.swift` | Moves data over from the app's old name |
| `Sources/Slova/Theme.swift` | Colors, glass, shadows, buttons |
| `Sources/Slova/DocsRenderer.swift` | Renders the documentation images |
| `Resources/*.lproj` | Interface translations |
| `scripts/` | Build, packaging, install, uninstall, icon, screenshots, strings check |
| `.github/workflows/` | CI build and tag-triggered releases |
