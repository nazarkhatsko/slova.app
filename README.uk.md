<div align="center">

<img src="docs/images/uk/banner.jpg" alt="Slovo — поповнюй англійський словник слово за словом" width="100%">

<br>

<img src="docs/images/icon.png" alt="Іконка Slovo" width="96">

# Slovo

**Маленький застосунок у рядку меню macOS, який перетворює кожне нове англійське слово на твій словниковий запас.**

[![macOS 15+](https://img.shields.io/badge/macOS-15%2B-5B5BF7?style=for-the-badge&logo=apple&logoColor=white)](#-вимоги)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?style=for-the-badge&logo=swift&logoColor=white)](Package.swift)
[![Реліз](https://img.shields.io/github/v/release/nazarkhatsko/Slovo?style=for-the-badge&color=9B5CF6&label=реліз)](https://github.com/nazarkhatsko/Slovo/releases)
[![Збірка](https://img.shields.io/github/actions/workflow/status/nazarkhatsko/Slovo/ci.yml?branch=main&style=for-the-badge&label=збірка&color=22C58B)](https://github.com/nazarkhatsko/Slovo/actions)

[English](README.md) · **Українська**

</div>

---

## 🚀 Встановлення однією командою

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/Slovo/main/scripts/remote-install.sh | bash
```

Завантажує останній реліз, встановлює його в `~/Applications`, вмикає пункт контекстного меню й запускає застосунок. Щоб оновитися, просто виконайте команду ще раз.

> [!TIP]
> Хочете звичний інсталятор? Завантажте **`Slovo-<версія>.dmg`** зі сторінки [Releases](https://github.com/nazarkhatsko/Slovo/releases) і перетягніть Slovo в *Applications*.
> Застосунок не нотаризовано, тож уперше відкрийте його через правий клік → **Відкрити**.

---

## ✨ Що вміє

<table>
<tr>
<td width="50%" valign="top">

### ⚡ Додавай слова звідусіль
Виділи слово в будь-якій програмі й натисни <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> — або правий клік → **Служби → Додати слово до словника**. Відкриється плаваюче вікно, де слово вже вписане, а **переклад українською готовий**.

</td>
<td width="50%" valign="top">

<img src="docs/images/uk/quick-add.jpg" alt="Вікно швидкого додавання">

</td>
</tr>
<tr>
<td width="50%" valign="top">

<img src="docs/images/uk/dictionary.jpg" alt="Вікно словника">

</td>
<td width="50%" valign="top">

### ✅ Відстежуй вивчене
Натисни <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd>, щоб відкрити словник. Кожне слово — пункт чек-листа: став галочку, коли запам'ятав. Вкладки *Вчу / Вивчено / Усі*, кільце прогресу, пошук і вимова допомагають не збитися.

</td>
</tr>
<tr>
<td width="50%" valign="top">

### 🙈 Перевіряй себе
Натисни 👁 — і переклади сховаються. Згадай значення, а потім наведи курсор, щоб перевірити.

</td>
<td width="50%" valign="top">

<img src="docs/images/uk/self-test.jpg" alt="Режим самоперевірки">

</td>
</tr>
</table>

### А ще

| | |
|---|---|
| 🌍 **Офлайн-переклад** | English → Українська прямо на твоєму Mac через Apple Translation — нічого нікуди не надсилається. |
| 🔊 **Вимова** | Послухай будь-яке слово одним кліком. |
| 🫥 **Не заважає** | Живе в рядку меню, без іконки в Dock, може запускатися разом із системою. |
| 🇬🇧 🇺🇦 **Дві мови** | Інтерфейс англійською та українською — перемикається в меню іконки → *Мова*. |
| 💾 **Твої дані — просто й прозоро** | Один JSON-файл: `~/Library/Application Support/Slovo/words.json`. |

---

## ⌨️ Гарячі клавіші

| Комбінація | Дія |
|---|---|
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> | Додати виділене слово (або щойно скопійоване) |
| <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>D</kbd> | Відкрити словник |
| <kbd>⏎</kbd> / <kbd>esc</kbd> | Зберегти / закрити вікно додавання |
| <kbd>⌘</kbd> <kbd>N</kbd> | Нове слово (у вікні словника) |

> [!IMPORTANT]
> Щоб <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> брав **виділене** слово, один раз дозвольте Slovo в
> **Системні параметри → Конфіденційність і безпека → Універсальний доступ**. macOS запитає про це під час першого натискання.

> [!NOTE]
> Для автоперекладу потрібен мовний пакет English → Українська. Натисніть **Завантажити** в банері вгорі вікна словника — це потрібно зробити лише раз.

---

## 📋 Вимоги

- macOS 15 Sequoia або новіша — Apple silicon чи Intel
- Для збірки з коду: Xcode Command Line Tools (`xcode-select --install`)

---

## 🛠 Збірка з вихідного коду

```bash
git clone https://github.com/nazarkhatsko/Slovo.git
cd Slovo
make install
```

<details>
<summary><b>Усі команди <code>make</code></b></summary>

| Команда | Що робить |
|---|---|
| `make install` | Зібрати, встановити в `~/Applications` і запустити |
| `make build` | Зібрати `build/Slovo.app` |
| `make run` | Зібрати й запустити з `build/` |
| `make package` | Релізні ZIP + DMG у `build/dist/` |
| `make screenshots` | Перегенерувати зображення для README (демо-дані) |
| `make uninstall` | Видалити застосунок (словник лишається) |
| `make clean` | Очистити кеш збірки — потрібно після перенесення теки проєкту |

Змінні середовища: `CONFIG=debug`, `VERSION=1.2.0`, `ARCHS="arm64 x86_64"`, `SIGN_IDENTITY="Developer ID Application: …"`, `DEST=/Applications`.

</details>

<details>
<summary><b>📦 Випуск релізу (GitHub Actions)</b></summary>

- **CI** — [`ci.yml`](.github/workflows/ci.yml) збирає кожен push у `main` і кожен pull request.
- **Release** — [`release.yml`](.github/workflows/release.yml) запускається, коли пушиться тег `v*` або публікується реліз. Збирає універсальний застосунок і додає до релізу `Slovo-<версія>.zip`, `Slovo-<версія>.dmg` та `SHA256SUMS.txt`.

```bash
git tag v1.0.0
git push origin v1.0.0
```

Команда встановлення завжди бере найновіший реліз.

</details>

<details>
<summary><b>🗂 Структура проєкту</b></summary>

| Шлях | Призначення |
|---|---|
| `Sources/Slovo/AppDelegate.swift` | Іконка в рядку меню, гарячі клавіші, сервіс контекстного меню, вибір мови |
| `Sources/Slovo/QuickAdd.swift` | Плаваюче вікно додавання та автопереклад |
| `Sources/Slovo/Dictionary.swift` | Вікно словника з чек-листом |
| `Sources/Slovo/SelectionReader.swift` | Читання виділеного тексту з інших програм |
| `Sources/Slovo/WordStore.swift` | Модель і збереження |
| `Sources/Slovo/Services.swift` | Стан перекладача, вимова, обробник служби |
| `Sources/Slovo/Theme.swift` | Кольори, скло, тіні, кнопки |
| `Sources/Slovo/DocsRenderer.swift` | Генерація зображень для README |
| `Resources/*.lproj` | Англійська та українська локалізації |
| `scripts/` | Збірка, пакування, встановлення, видалення, іконка та скриншоти |
| `.github/workflows/` | CI-збірка та релізні бандли за тегом |

</details>

---

## 🩺 Якщо щось не працює

<details>
<summary><b>У контекстному меню немає пункту</b></summary>

Повністю закрийте (<kbd>⌘</kbd> <kbd>Q</kbd>) і знову відкрийте програму, де клацаєте правою кнопкою — програми зчитують список служб під час запуску. У Safari та більшості програм пункт лежить у підменю **Служби (Services)**. Деякі програми (Telegram, Slack, VS Code…) взагалі не показують служби — там користуйтеся <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd>.

</details>

<details>
<summary><b><code>PCH was compiled with module cache path …</code></b></summary>

Теку проєкту перенесено. Виконайте `make clean && make install`.

</details>

<details>
<summary><b>Видалення</b></summary>

```bash
rm -rf ~/Applications/Slovo.app                 # застосунок
rm -rf ~/Library/Application\ Support/Slovo     # ваш словник (необов'язково)
```

</details>

<div align="center">
<br>
<sub>Зроблено з 💜 для всіх, хто вивчає англійську.</sub>
</div>
