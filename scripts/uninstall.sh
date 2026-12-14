#!/usr/bin/env bash
# Removes Slovo.app. The dictionary (words.json) is kept unless you pass --purge.
set -euo pipefail

DEST="${DEST:-$HOME/Applications}"
pkill -x Slovo 2>/dev/null || true
rm -rf "$DEST/Slovo.app" "/Applications/Slovo.app" 2>/dev/null || true
/System/Library/CoreServices/pbs -update || true

if [[ "${1:-}" == "--purge" ]]; then
    rm -rf "$HOME/Library/Application Support/Slovo"
    defaults delete local.slovo.app 2>/dev/null || true
    echo "✓ Slovo and all of its data have been removed."
else
    echo "✓ Slovo removed. Your dictionary is kept in ~/Library/Application Support/Slovo/words.json"
fi
