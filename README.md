# Slovo — a personal English dictionary for macOS

**English** · [Українська](README.uk.md)

Slovo lives in the menu bar. Add English words from any app, get an automatic Ukrainian translation, and tick off the words you've learned.

## Install

One command — downloads the latest release, installs it into `~/Applications` and launches it:

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/Slovo/main/scripts/remote-install.sh | bash
```

Run the same command again to update. Options: `SLOVO_VERSION=v1.2.0` (a specific release), `SLOVO_DEST=/Applications` (another location).

**Manual install:** download `Slovo-<version>.dmg` from [Releases](https://github.com/nazarkhatsko/Slovo/releases), open it and drag Slovo into *Applications*. The app isn't notarized, so on first launch right-click it → **Open**, or run `xattr -dr com.apple.quarantine /Applications/Slovo.app`.

## Features
- **⌃⌥W** — quick-add window. It picks up the word selected in the frontmost app (requires Accessibility access); otherwise it uses a word you've just copied with ⌘C.
- **Right-click a selected word → Services → “Add to Slovo Dictionary”.**
- **⌃⌥D** — the dictionary window: a checklist with *Learning / Learned / All* tabs, a progress ring, search, pronunciation and a self-test mode (👁 blurs translations until you hover).
- **Automatic EN → UK translation**, fully offline (Apple Translation). The language pack is downloaded once from the dictionary window.
- Runs in the background with no Dock icon; optional launch at login.
- Interface in **English and Ukrainian** — switch it from the menu-bar icon → *Language*.

## Requirements
- macOS 15 or later
- Xcode Command Line Tools (full Xcode is not required): `xcode-select --install`

## Build from source
```bash
make install     # build, install into ~/Applications and launch
make build       # only build build/Slovo.app
make run         # build and run from build/
make package     # release ZIP + DMG in build/dist/
make uninstall   # remove the app (the dictionary is kept)
make clean       # delete build caches (run this if you move the project folder)
```

Environment variables: `CONFIG=debug`, `VERSION=1.2.0`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

## Releases (GitHub Actions)
- **CI** (`.github/workflows/ci.yml`) builds the app on every push to `main` and every pull request, and attaches the packages as a workflow artifact.
- **Release** (`.github/workflows/release.yml`) runs when a `v*` tag is pushed or a release is published on GitHub. It builds a universal (Apple silicon + Intel) app and attaches `Slovo-<version>.zip`, `Slovo-<version>.dmg` and `SHA256SUMS.txt` to the release.

To publish a version:
```bash
git tag v1.0.0
git push origin v1.0.0
```
Or create a release with a new `v1.0.0` tag on GitHub — the bundles are added to it automatically. A build can be repeated from *Actions → Release → Run workflow*.

To build the same packages locally: `make package` (output in `build/dist/`).

## Permissions
To let **⌃⌥W** pick up the selected word, allow Slovo in
**System Settings → Privacy & Security → Accessibility**. macOS asks for it the first time you press ⌃⌥W; you can also use the menu-bar item *Allow ⌃⌥W to Pick Up the Selected Word…*.
The build is signed with a stable designated requirement, so the permission survives rebuilds.

## Troubleshooting
- **No item in the context menu** — fully quit (⌘Q) and reopen the app you're right-clicking in. In Safari and most apps the item is inside the *Services* submenu. Some apps (Telegram, Slack, VS Code…) don't show Services at all — use ⌃⌥W there.
- **`PCH was compiled with module cache path …`** — the project folder was moved; run `make clean && make install`.

## Data
`~/Library/Application Support/Slovo/words.json` — plain JSON, easy to back up.

## Project layout
| Path | Purpose |
|---|---|
| `Sources/Slovo/AppDelegate.swift` | Menu-bar item, hotkeys, context-menu service, language switch |
| `Sources/Slovo/QuickAdd.swift` | Floating quick-add panel and auto-translation |
| `Sources/Slovo/Dictionary.swift` | Dictionary window with the checklist |
| `Sources/Slovo/SelectionReader.swift` | Reads the selected text from other apps |
| `Sources/Slovo/WordStore.swift` | Model and persistence |
| `Sources/Slovo/Services.swift` | Translator state, speech, Services handler |
| `Sources/Slovo/Theme.swift` | Colors, glass, shadows, buttons |
| `Resources/*.lproj` | English and Ukrainian localizations |
| `scripts/` | Build, packaging, install (local and one-line remote), uninstall, icon generation |
| `.github/workflows/` | CI build and tag-triggered release bundles |
