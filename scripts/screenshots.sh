#!/usr/bin/env bash
# Renders the README images (banner, icon and screenshots in English and Ukrainian)
# into docs/images/ using demo data. Your own dictionary is never touched.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/build.sh"

BIN="$ROOT/build/Slovo.app/Contents/MacOS/Slovo"
for lang in en uk; do
    echo "▸ Rendering screenshots ($lang)…"
    "$BIN" --render-docs "$ROOT/docs/images/$lang" -AppleLanguages "($lang)"

    # Keep the repository light: screenshots as JPEG, at most 1400 px wide (the banner keeps 1600).
    for png in "$ROOT/docs/images/$lang"/*.png; do
        jpg="${png%.png}.jpg"
        width=1400; [[ "$(basename "$png")" == banner.png ]] && width=1600
        sips -s format jpeg -s formatOptions 85 --resampleWidth "$width" "$png" --out "$jpg" >/dev/null
        rm "$png"
    done
done
echo "✓ Images are in docs/images/"
