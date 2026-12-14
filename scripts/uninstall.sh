#!/usr/bin/env bash
# Removes Slova.app. The dictionary (words.json) is kept unless you pass --purge.
set -euo pipefail

DEST="${DEST:-$HOME/Applications}"
pkill -x Slova 2>/dev/null || true
rm -rf "$DEST/Slova.app" "/Applications/Slova.app" 2>/dev/null || true
/System/Library/CoreServices/pbs -update || true

if [[ "${1:-}" == "--purge" ]]; then
    rm -rf "$HOME/Library/Application Support/Slova"
    defaults delete local.slova.app 2>/dev/null || true
    echo "✓ Slova and all of its data have been removed."
else
    echo "✓ Slova removed. Your dictionary is kept in ~/Library/Application Support/Slova/words.json"
fi
