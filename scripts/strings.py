#!/usr/bin/env python3
"""Keeps the translation files in sync with Sources/Slova/Strings.swift.

  python3 scripts/strings.py          # regenerate en.lproj/Localizable.strings (the template)
  python3 scripts/strings.py --check  # verify every language has every key (used by CI)
"""
import pathlib, re, sys

root = pathlib.Path(__file__).resolve().parent.parent
source = (root / "Sources/Slova/Strings.swift").read_text()
resources = root / "Resources"

# String(localized: "key", defaultValue: "text \(arg)") — interpolations become %lld (Int) / %@ (String)
pattern = re.compile(r'String\(localized:\s*"([^"]+)",\s*(?:\n\s*)?defaultValue:\s*"((?:[^"\\]|\\.)*)"\)')
int_args = set(re.findall(r'(\w+): Int', source))

def to_format(text):
    def repl(m):
        name = m.group(1)
        return "%lld" if name in int_args else "%@"
    return re.sub(r'\\\((\w+)\)', repl, text)

entries = [(k, to_format(v)) for k, v in pattern.findall(source)]
keys = [k for k, _ in entries]
dupes = {k for k in keys if keys.count(k) > 1}
if dupes:
    sys.exit(f"duplicate keys: {sorted(dupes)}")

def parse(path):
    return dict(re.findall(r'^"((?:[^"\\]|\\.)+)"\s*=\s*"((?:[^"\\]|\\.)*)";', path.read_text(), re.M))

def placeholders(s):
    return sorted(re.findall(r'%(?:\d+\$)?(?:lld|@)', s))

if "--check" not in sys.argv:
    lines = ["/* English — generated from Sources/Slova/Strings.swift by scripts/strings.py. Do not edit by hand.",
             "   Copy this file to <language>.lproj/Localizable.strings to start a new translation. */", ""]
    group = None
    for key, value in entries:
        g = key.split(".")[0]
        if g != group:
            if group: lines.append("")
            lines.append(f"/* {g} */")
            group = g
        lines.append(f'"{key}" = "{value}";')
    (resources / "en.lproj/Localizable.strings").write_text("\n".join(lines) + "\n")
    print(f"✓ en.lproj/Localizable.strings — {len(entries)} strings")

reference = dict(entries)
ok = True
for lproj in sorted(resources.glob("*.lproj")):
    path = lproj / "Localizable.strings"
    if lproj.name == "en.lproj" or not path.exists():
        continue
    have = parse(path)
    missing = [k for k in reference if k not in have]
    extra = [k for k in have if k not in reference]
    wrong = [k for k in reference if k in have and placeholders(have[k]) != placeholders(reference[k])]
    for title, items in (("missing", missing), ("unused", extra), ("placeholder mismatch", wrong)):
        if items:
            ok = False
            print(f"✗ {lproj.name}: {title}: {', '.join(items)}")
    if not (missing or extra or wrong):
        print(f"✓ {lproj.name}: {len(have)} strings")
sys.exit(0 if ok else 1)
