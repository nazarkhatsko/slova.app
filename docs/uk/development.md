<sub>[← Slova](../../README.uk.md) · [Посібник](guide.md) · [Встановлення](install.md) · [Проблеми](troubleshooting.md) · **Розробка** · [English](../en/development.md)</sub>

# 🛠 Розробка

## Збірка з вихідного коду

Потрібні Xcode Command Line Tools: `xcode-select --install`.

```bash
git clone https://github.com/nazarkhatsko/slova.app.git
cd slova.app
make install
```

| Команда | Що робить |
|---|---|
| `make install` | Зібрати, встановити в `~/Applications` і запустити |
| `make build` | Зібрати `build/Slova.app` |
| `make run` | Зібрати й запустити з `build/` |
| `make test` | Запустити юніт-тести |
| `make package` | Релізні ZIP + DMG у `build/dist/` |
| `make screenshots` | Перегенерувати зображення для документації (демо-дані) |
| `make strings` | Оновити англійський шаблон рядків і перевірити всі переклади |
| `make uninstall` | Видалити застосунок (словник лишається) |
| `make clean` | Очистити кеш збірки. Потрібно після перенесення теки проєкту |

Змінні середовища: `CONFIG=debug`, `VERSION=1.2.0`, `ARCHS="arm64 x86_64"`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

## Релізи

- **CI:** [`ci.yml`](../../.github/workflows/ci.yml) збирає кожен push у `main` і кожен pull request та перевіряє переклади.
- **Release:** [`release.yml`](../../.github/workflows/release.yml) запускається, коли пушиться тег `v*` або публікується реліз. Збирає універсальний застосунок і додає до релізу `Slova.dmg`, `Slova-<версія>.dmg`, `Slova-<версія>.zip` та `SHA256SUMS.txt`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

Посилання на завантаження й команда встановлення завжди ведуть на найновіший реліз.

## 🌐 Переклад Slova

Кожен рядок інтерфейсу має сталий ключ у [`Strings.swift`](../../Sources/UI/Strings.swift), а англійський текст — типове значення. Щоб додати мову інтерфейсу, наприклад іспанську:

1. Скопіюй `Resources/en.lproj` у `Resources/es.lproj`.
2. Переклади значення в `Localizable.strings`, `Localizable.stringsdict` (множини) та `ServicesMenu.strings`. Залиш `%@` і `%lld` як є.
3. Додай `es` до `CFBundleLocalizations` у [`Resources/Info.plist`](../../Resources/Info.plist).
4. Виконай `make strings`. Команда покаже пропущені ключі чи зламані плейсхолдери. CI запускає ту саму перевірку.

Нова мова сама з'явиться в Налаштуваннях → *Мова застосунку*.

## Архітектура

Slova — це Swift-пакет, розбитий на шари. Кожен модуль залежить лише від шарів над ним, тож модель нічого не знає про AppKit, а екран — про вікна.

```
Core ─────────────┐
  ├── Platform    │
  └── UI          │
        └── Features/QuickAdd · Dictionary · Quiz · Settings
              └── Slova (застосунок)
```

| Модуль | Шлях | Що всередині |
|---|---|---|
| `Core` | `Sources/Core` | `Word`, `WordStore` (збереження в JSON), `Preferences` (усі ключі UserDefaults), коди й назви мов, `LanguageDetector`, `LanguagePairResolver`, `Review` і `QuizSession` (інтервальні повторення), `TextCleaner`, `LegacyMigration`. Лише Foundation, покрито юніт-тестами. |
| `Platform` | `Sources/Platform` | Системні сервіси macOS: `TranslationService` (Apple Translation), `SpeechService`, `SelectionReader` (Універсальний доступ + ⌘C), `HotKeyCenter` (Carbon), `LoginItem`, `InterfaceLanguage`. |
| `UI` | `Sources/UI` | Дизайн-система (`Palette`, скло, кнопки, `LanguageMenu`), усі рядки (`L10n`) і значення середовища: `appActions`, `speak`, `isSnapshot`. Без стану застосунку. |
| `QuickAddFeature` | `Sources/Features/QuickAdd` | Картка швидкого додавання: `QuickAddModel` (визначення мови, переклад, збереження) і `QuickAddView`. |
| `DictionaryFeature` | `Sources/Features/Dictionary` | Вікно словника, рядки слів, редагування. |
| `QuizFeature` | `Sources/Features/Quiz` | Розділ квізу в головному вікні: `QuizModel` і `QuizView`. Саме планування повторень (`Review`, `QuizSession`) живе в `Core`. |
| `SettingsFeature` | `Sources/Features/Settings` | Форма Налаштувань. |
| `Slova` | `Sources/Slova` | Застосунок: `AppEnvironment` (точка збирання), `MainView` (словник і квіз в одному вікні), `WindowRouter` і контролери вікон, меню, гарячі клавіші, пункт «Служби», `DocsRenderer`. |

**Як усе поєднано**

- **Одна точка збирання.** `AppEnvironment.live()` один раз створює сховище, налаштування й сервіси. Більше ніхто їх не створює, тож синглтонів для стану застосунку немає.
- **Впровадження залежностей через середовище SwiftUI.** Observable-об'єкти (`@Observable`) передаються через `.environment(_:)`, а екрани читають їх через `@Environment(WordStore.self)`.
- **Навігація як дії.** Екрани викликають `appActions.openDictionary()` і не торкаються вікон; що це означає, вирішує `WindowRouter`.
- **Логіка в моделях, а не у вью.** `QuickAddModel` відповідає за визначення мови, переклад і збереження; `WordStore.words(filter:language:query:)` — за фільтрування й сортування.
- **Знімки екрана використовують той самий код.** `DocsRenderer` створює власне `AppEnvironment` з демо-словами, тимчасовими налаштуваннями й «завантаженими» мовними пакетами та вмикає `isSnapshot`, тож дані користувача не читаються.

Тести запускаються через `make test` (або `swift test`).
