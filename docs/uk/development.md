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

Кожен рядок інтерфейсу має сталий ключ у [`Strings.swift`](../../Sources/Slova/Strings.swift), а англійський текст — типове значення. Щоб додати мову інтерфейсу, наприклад іспанську:

1. Скопіюй `Resources/en.lproj` у `Resources/es.lproj`.
2. Переклади значення в `Localizable.strings`, `Localizable.stringsdict` (множини) та `ServicesMenu.strings`. Залиш `%@` і `%lld` як є.
3. Додай `es` до `CFBundleLocalizations` у [`Resources/Info.plist`](../../Resources/Info.plist).
4. Виконай `make strings`. Команда покаже пропущені ключі чи зламані плейсхолдери. CI запускає ту саму перевірку.

Нова мова сама з'явиться в Налаштуваннях → *Мова застосунку*.

## Структура проєкту

| Шлях | Призначення |
|---|---|
| `Sources/Slova/AppDelegate.swift` | Іконка в рядку меню, гарячі клавіші, сервіс контекстного меню |
| `Sources/Slova/QuickAdd.swift` | Плаваюче вікно додавання та автопереклад |
| `Sources/Slova/Dictionary.swift` | Вікно словника з чек-листом |
| `Sources/Slova/Settings.swift` | Вікно налаштувань |
| `Sources/Slova/Languages.swift` | Пари мов, назви, визначення мови, налаштування |
| `Sources/Slova/Strings.swift` | Усі рядки інтерфейсу за ключами (`L10n`) |
| `Sources/Slova/SelectionReader.swift` | Читання виділеного тексту з інших програм |
| `Sources/Slova/WordStore.swift` | Модель і збереження |
| `Sources/Slova/Services.swift` | Доступність перекладача, вимова, обробник служби |
| `Sources/Slova/Migration.swift` | Перенесення даних зі старої назви застосунку |
| `Sources/Slova/Theme.swift` | Кольори, скло, тіні, кнопки |
| `Sources/Slova/DocsRenderer.swift` | Генерація зображень для документації |
| `Resources/*.lproj` | Переклади інтерфейсу |
| `scripts/` | Збірка, пакування, встановлення, видалення, іконка, скриншоти, перевірка рядків |
| `.github/workflows/` | CI-збірка та релізи за тегом |
