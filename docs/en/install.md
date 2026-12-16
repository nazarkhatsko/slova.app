<sub>[← Slova](../../README.md) · [Guide](guide.md) · **Install** · [Troubleshooting](troubleshooting.md) · [Development](development.md) · [Українська](../uk/install.md)</sub>

# 🚀 Install

**Requires** macOS 15 Sequoia or later, on Apple silicon or Intel.

## Download

1. Download **[Slova.dmg](https://github.com/nazarkhatsko/slova.app/releases/latest/download/Slova.dmg)** from the latest release.
2. Open it and drag **Slova** into *Applications*.
3. The app isn't notarized, so open it the first time with right-click → **Open**.

If macOS still blocks it, run:

```bash
xattr -dr com.apple.quarantine /Applications/Slova.app
```

All versions are on the [Releases](https://github.com/nazarkhatsko/slova.app/releases) page.

## One-line install

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/slova.app/main/scripts/remote-install.sh | bash
```

This downloads the latest release, installs it into `~/Applications`, enables the context-menu item and launches the app. Run it again any time to update.

## From source

See [Development](development.md).

## First run

1. Look for the Slova icon in the menu bar. There's no Dock icon.
2. Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> on a selected word and allow Accessibility access when macOS asks.
3. Download the language pack when Slova offers it.

## Uninstall

```bash
rm -rf ~/Applications/Slova.app /Applications/Slova.app   # the app
rm -rf ~/Library/Application\ Support/Slova               # your dictionary (optional)
```
