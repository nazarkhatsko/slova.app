<sub>[← Slova](../../README.md) · **Guide** · [Install](install.md) · [Troubleshooting](troubleshooting.md) · [Development](development.md) · [Українська](../uk/guide.md)</sub>

# 📖 Guide

## ⚡ Add a word from anywhere

Select a word in any app and press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd>, or right-click and choose **Services → Add to Slova Dictionary**. A floating panel opens with the word filled in, **its language detected** and the **translation ready**.

If the language guess is wrong, click the language chip to pick another, or use ⇄ to swap the direction. Press <kbd>⏎</kbd> to save or <kbd>esc</kbd> to close.

<img src="../images/en/quick-add.jpg" alt="Quick-add panel" width="560">

> [!IMPORTANT]
> To let <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> pick up the **selected** word, allow Slova once in
> **System Settings → Privacy & Security → Accessibility**. macOS asks for it the first time you press the shortcut.
> Without it, Slova uses the word you've just copied.

## ✅ Track what you've learned

Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> to open your dictionary. Every word is a checklist item: tick it once it sticks. The window has:

- *Learning*, *Learned* and *All* tabs;
- a progress ring;
- search;
- a language filter, which appears once you have words in more than one language;
- pronunciation on every word;
- editing of a word, its translation, a note and its languages.

<img src="../images/en/dictionary.jpg" alt="Dictionary window" width="720">

## 🙈 Test yourself

Hit the 👁 button and translations turn into blanks. Recall the meaning, then hover to check.

<img src="../images/en/self-test.jpg" alt="Self-test mode" width="720">

## 🃏 Quiz

The quiz lives in the main window, next to the dictionary: switch with **Dictionary | Quiz** at the top or <kbd>⌘</kbd> <kbd>1</kbd> / <kbd>⌘</kbd> <kbd>2</kbd>. Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>Q</kbd> to jump straight to it from anywhere. The badge and the menu-bar menu show how many words are due.

- **Cards** — see the word, press <kbd>space</kbd> to flip it, then answer **Remembered** <kbd>→</kbd> or **Forgot** <kbd>←</kbd>.
- **Multiple choice** — pick the right translation out of four with <kbd>1</kbd>–<kbd>4</kbd>.

Slova schedules reviews for you with spaced repetition. A word you remember comes back later and later: tomorrow, in 3 days, in a week, and so on. After five right answers in a row it's ticked as learned. A word you forget comes back right away, later in the same session. Words without a translation aren't quizzed.

<img src="../images/en/quiz.jpg" alt="Quiz" width="560">

## 🌍 Languages & appearance

Open **Settings** with <kbd>⌘</kbd> <kbd>,</kbd>.

- **Language of new words** — *Detect automatically* by default, or pin one, e.g. Spanish.
- **Translate into** — the language translations are written in.
- **Appearance** — *Auto* follows your Mac; or pick *Light* or *Dark*.
- **App language** — follows your Mac; override it here if you like. The interface is available in English and Ukrainian.

<img src="../images/en/settings.jpg" alt="Settings" width="520">

Translation runs offline through Apple Translation. It supports English, Spanish, German, French, Italian, Portuguese, Polish, Ukrainian, Japanese, Chinese and more. Nothing is sent anywhere.

> [!NOTE]
> Each language pair, e.g. Spanish → Ukrainian, needs an offline language pack. Slova offers to download it the first time: click **Download** in the dictionary window or in Settings. It's a one-time step per pair.

## ⌨️ Shortcuts

| Shortcut | Action |
|---|---|
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> | Add the selected word (or one you've just copied) |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> | Open the dictionary |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>Q</kbd> | Start a quiz |
| <kbd>space</kbd> · <kbd>←</kbd> <kbd>→</kbd> · <kbd>1</kbd>–<kbd>4</kbd> | Flip a card · answer · pick an option (in the quiz) |
| <kbd>⏎</kbd> / <kbd>esc</kbd> | Save / close the quick-add panel |
| <kbd>⌘</kbd> <kbd>N</kbd> | New word (in the dictionary window) |
| <kbd>⌘</kbd> <kbd>1</kbd> / <kbd>⌘</kbd> <kbd>2</kbd> | Dictionary / Quiz (in the main window) |
| <kbd>⌘</kbd> <kbd>,</kbd> | Settings |

## 💾 Your data

Everything lives in one JSON file: `~/Library/Application Support/Slova/words.json`. Back it up, sync it or edit it as you like.
