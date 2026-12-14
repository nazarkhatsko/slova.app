<div align="center">

<img src="docs/images/en/banner.jpg" alt="Slovo — build your vocabulary in any language, one word at a time" width="100%">

<br>

<img src="docs/images/icon.png" alt="Slovo icon" width="96">

# Slovo

**A tiny menu-bar app for macOS that turns every foreign word you meet into vocabulary you keep — in any language.**

[![macOS 15+](https://img.shields.io/badge/macOS-15%2B-5B5BF7?style=for-the-badge&logo=apple&logoColor=white)](#-requirements)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?style=for-the-badge&logo=swift&logoColor=white)](Package.swift)
[![Release](https://img.shields.io/github/v/release/nazarkhatsko/Slovo?style=for-the-badge&color=9B5CF6&label=release)](https://github.com/nazarkhatsko/Slovo/releases)
[![Build](https://img.shields.io/github/actions/workflow/status/nazarkhatsko/Slovo/ci.yml?branch=main&style=for-the-badge&label=build&color=22C58B)](https://github.com/nazarkhatsko/Slovo/actions)

**English** · [Українська](README.uk.md)

</div>

---

## 🚀 Install in one line

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/Slovo/main/scripts/remote-install.sh | bash
```

Downloads the latest release, installs it into `~/Applications`, enables the context-menu item and launches the app. Run it again any time to update.

> [!TIP]
> Prefer a classic installer? Grab **`Slovo-<version>.dmg`** from [Releases](https://github.com/nazarkhatsko/Slovo/releases) and drag Slovo into *Applications*.
> The app isn't notarized, so open it the first time with right-click → **Open**.

---

## ✨ What it does

<table>
<tr>
<td width="50%" valign="top">

### ⚡ Add a word from anywhere
Select a word in any app and press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> — or right-click → **Services → Add to Slovo Dictionary**. A floating panel opens with the word filled in, **its language detected** and the **translation ready**.

English, Spanish, German, Ukrainian… if the guess is wrong, click the language chip, or use ⇄ to swap the direction.

</td>
<td width="50%" valign="top">

<img src="docs/images/en/quick-add.jpg" alt="Quick-add panel">

</td>
</tr>
<tr>
<td width="50%" valign="top">

<img src="docs/images/en/dictionary.jpg" alt="Dictionary window">

</td>
<td width="50%" valign="top">

### ✅ Track what you've learned
Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> to open your dictionary. Every word is a checklist item: tick it once it sticks. *Learning / Learned / All* tabs, a progress ring, search, a language filter and pronunciation keep you on track.

</td>
</tr>
<tr>
<td width="50%" valign="top">

### 🙈 Test yourself
Hit the 👁 button and translations turn into blanks. Recall the meaning, then hover to check.

</td>
<td width="50%" valign="top">

<img src="docs/images/en/self-test.jpg" alt="Self-test mode">

</td>
</tr>
<tr>
<td width="50%" valign="top">

<img src="docs/images/en/settings.jpg" alt="Settings">

</td>
<td width="50%" valign="top">

### 🌍 Any language, your way
In **Settings** (<kbd>⌘</kbd> <kbd>,</kbd>) choose the language of new words — *Detect automatically* by default, or pin one, e.g. Spanish — and the language to translate into. The interface language follows your Mac, or you can override it there.

</td>
</tr>
</table>

### And also

| | |
|---|---|
| 🌐 **Offline translation** | Every pair Apple Translation supports — English, Spanish, German, French, Italian, Portuguese, Polish, Ukrainian, Japanese, Chinese and more — right on your Mac. Nothing is sent anywhere. |
| 🔊 **Pronunciation** | Hear any word with one click, in its own language. |
| 🫥 **Stays out of the way** | Lives in the menu bar, no Dock icon, optional launch at login. |
| 🗣 **Interface in English and Ukrainian** | Picked automatically from your Mac's language, or set it in Settings. [More translations welcome](#-translating-slovo)! |
| 💾 **Your data, plain and simple** | One JSON file: `~/Library/Application Support/Slovo/words.json`. |

---

## ⌨️ Shortcuts

| Shortcut | Action |
|---|---|
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> | Add the selected word (or one you've just copied) |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> | Open the dictionary |
| <kbd>⏎</kbd> / <kbd>esc</kbd> | Save / close the quick-add panel |
| <kbd>⌘</kbd> <kbd>N</kbd> | New word (in the dictionary window) |
| <kbd>⌘</kbd> <kbd>,</kbd> | Settings |

> [!IMPORTANT]
> To let <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> pick up the **selected** word, allow Slovo once in
> **System Settings → Privacy & Security → Accessibility**. macOS asks for it the first time you press the shortcut.

> [!NOTE]
> Auto-translation needs an offline language pack for each pair, e.g. Spanish → Ukrainian. Slovo offers to download it the first time — click **Download** in the dictionary window or in Settings. It's a one-time step per pair.

---

## 📋 Requirements

- macOS 15 Sequoia or later — Apple silicon or Intel
- To build from source: Xcode Command Line Tools (`xcode-select --install`)

---

## 🛠 Build from source

```bash
git clone https://github.com/nazarkhatsko/Slovo.git
cd Slovo
make install
```

<details>
<summary><b>All <code>make</code> targets</b></summary>

| Command | What it does |
|---|---|
| `make install` | Build, install into `~/Applications` and launch |
| `make build` | Build `build/Slovo.app` |
| `make run` | Build and run from `build/` |
| `make package` | Release ZIP + DMG in `build/dist/` |
| `make screenshots` | Re-render the images in this README (demo data) |
| `make strings` | Regenerate the English strings template and check every translation |
| `make uninstall` | Remove the app (your dictionary is kept) |
| `make clean` | Delete build caches — run it after moving the project folder |

Environment variables: `CONFIG=debug`, `VERSION=1.2.0`, `ARCHS="arm64 x86_64"`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

</details>

<details>
<summary><b>📦 Publishing a release (GitHub Actions)</b></summary>

- **CI** — [`ci.yml`](.github/workflows/ci.yml) builds every push to `main` and every pull request.
- **Release** — [`release.yml`](.github/workflows/release.yml) runs when a `v*` tag is pushed or a release is published. It builds a universal app and attaches `Slovo-<version>.zip`, `Slovo-<version>.dmg` and `SHA256SUMS.txt`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

The one-line installer always picks up the newest release.

</details>

<details>
<summary><b>🗂 Project layout</b></summary>

| Path | Purpose |
|---|---|
| `Sources/Slovo/AppDelegate.swift` | Menu-bar item, hotkeys, context-menu service |
| `Sources/Slovo/QuickAdd.swift` | Floating quick-add panel and auto-translation |
| `Sources/Slovo/Dictionary.swift` | Dictionary window with the checklist |
| `Sources/Slovo/Settings.swift` | Settings window |
| `Sources/Slovo/Languages.swift` | Language pairs, names, detection, preferences |
| `Sources/Slovo/Strings.swift` | Every user-facing string, by key (`L10n`) |
| `Sources/Slovo/SelectionReader.swift` | Reads the selected text from other apps |
| `Sources/Slovo/WordStore.swift` | Model and persistence |
| `Sources/Slovo/Services.swift` | Translator availability, speech, Services handler |
| `Sources/Slovo/Theme.swift` | Colors, glass, shadows, buttons |
| `Sources/Slovo/DocsRenderer.swift` | Renders the README images |
| `Resources/*.lproj` | Interface translations (`Localizable.strings`, plurals in `.stringsdict`) |
| `scripts/` | Build, packaging, install, uninstall, icon, screenshots, strings check |
| `.github/workflows/` | CI build and tag-triggered release bundles |

</details>

---

## 🌐 Translating Slovo

Every string lives under a stable key in [`Strings.swift`](Sources/Slovo/Strings.swift); the English text is the default. To add an interface language — say, Spanish:

1. Copy `Resources/en.lproj` to `Resources/es.lproj` and translate the values in `Localizable.strings`, `Localizable.stringsdict` (plurals) and `ServicesMenu.strings`. Keep `%@` and `%lld`.
2. Add `es` to `CFBundleLocalizations` in [`Resources/Info.plist`](Resources/Info.plist).
3. Run `make strings` — it lists any missing keys or broken placeholders. CI runs the same check.

The new language appears in Settings → *App language* automatically.

---

## 🩺 Troubleshooting

<details>
<summary><b>The item doesn't show up in the right-click menu</b></summary>

Fully quit (<kbd>⌘</kbd> <kbd>Q</kbd>) and reopen the app you're right-clicking in — apps read the Services list at launch. In Safari and most apps the item lives in the **Services** submenu. Some apps (Telegram, Slack, VS Code…) don't show Services at all — use <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> there.

</details>

<details>
<summary><b><code>PCH was compiled with module cache path …</code></b></summary>

The project folder was moved. Run `make clean && make install`.

</details>

<details>
<summary><b>Uninstall</b></summary>

```bash
rm -rf ~/Applications/Slovo.app                 # the app
rm -rf ~/Library/Application\ Support/Slovo     # your dictionary (optional)
```

</details>

<div align="center">
<br>
<sub>Made with 💜 for everyone learning a language.</sub>
</div>
