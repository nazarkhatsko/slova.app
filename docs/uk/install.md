<sub>[← Slova](../../README.uk.md) · [Посібник](guide.md) · **Встановлення** · [Проблеми](troubleshooting.md) · [Розробка](development.md) · [English](../en/install.md)</sub>

# 🚀 Встановлення

**Потрібно:** macOS 15 Sequoia або новіша, Apple silicon чи Intel.

## Завантаження

1. Завантаж **[Slova.dmg](https://github.com/nazarkhatsko/slova.app/releases/latest/download/Slova.dmg)** з останнього релізу.
2. Відкрий його й перетягни **Slova** в *Applications*.
3. Застосунок не нотаризовано, тож уперше відкрий його через правий клік → **Відкрити**.

Якщо macOS усе одно блокує запуск, виконай:

```bash
xattr -dr com.apple.quarantine /Applications/Slova.app
```

Усі версії є на сторінці [Releases](https://github.com/nazarkhatsko/slova.app/releases).

## Встановлення однією командою

```bash
curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/slova.app/main/scripts/remote-install.sh | bash
```

Команда завантажує останній реліз, встановлює його в `~/Applications`, вмикає пункт контекстного меню й запускає застосунок. Щоб оновитися, просто виконай її ще раз.

## З вихідного коду

Див. [Розробка](development.md).

## Перший запуск

1. Знайди іконку Slova в рядку меню. Іконки в Dock немає.
2. Виділи слово, натисни <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>W</kbd> і дозволь Універсальний доступ, коли macOS запитає.
3. Завантаж мовний пакет, коли Slova запропонує.

## Видалення

```bash
rm -rf ~/Applications/Slova.app /Applications/Slova.app   # застосунок
rm -rf ~/Library/Application\ Support/Slova               # твій словник (необов'язково)
```
