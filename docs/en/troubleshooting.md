<sub>[← Slova](../../README.md) · [Guide](guide.md) · [Install](install.md) · **Troubleshooting** · [Development](development.md) · [Українська](../uk/troubleshooting.md)</sub>

# 🩺 Troubleshooting

### The item doesn't show up in the right-click menu

Fully quit (<kbd>⌘</kbd> <kbd>Q</kbd>) and reopen the app you're right-clicking in: apps read the Services list at launch. In Safari and most apps the item is in the **Services** submenu.

Some apps, such as Telegram, Slack and VS Code, don't show Services at all. Use <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> there.

### <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> doesn't pick up the selected word

Allow Slova in **System Settings → Privacy & Security → Accessibility**. If it's already on there, turn it off and on again.

### No translation appears

The language pack for that pair isn't downloaded yet. Click **Download** in the dictionary window or in Settings. You can also manage packs in **System Settings → General → Language & Region → Translation Languages**.

### The language was detected wrong

Short words can look alike in several languages. Click the language chip in the quick-add panel to pick the right one, or pin the language of new words in Settings.

### "Slova can't be opened because Apple cannot check it"

The app isn't notarized. Right-click it → **Open**, or run:

```bash
xattr -dr com.apple.quarantine /Applications/Slova.app
```

### `PCH was compiled with module cache path …` when building

The project folder was moved. Run `make clean && make install`.
