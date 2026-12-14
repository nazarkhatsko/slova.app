#!/usr/bin/env bash
# Builds and installs Slova into ~/Applications (or DEST=/Applications ./scripts/install.sh),
# registers the context-menu item (macOS Services) and launches the app.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${DEST:-$HOME/Applications}"
APP_NAME="Slova"
SERVICE_TITLE="Add to Slova Dictionary"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

"$ROOT/scripts/build.sh"

echo "▸ Stopping the running $APP_NAME (if any)…"
pkill -x "$APP_NAME" 2>/dev/null || true
sleep 0.5

# The app used to be called "Slovo": remove the old copy (its dictionary is migrated on first launch).
LEGACY="Slo""vo"
if [ -d "$DEST/$LEGACY.app" ] || [ -d "/Applications/$LEGACY.app" ]; then
    echo "▸ Removing the old $LEGACY.app…"
    pkill -x "$LEGACY" 2>/dev/null || true
    "$LSREGISTER" -u "$DEST/$LEGACY.app" 2>/dev/null || true
    rm -rf "$DEST/$LEGACY.app" 2>/dev/null || true
    rm -rf "/Applications/$LEGACY.app" 2>/dev/null || true
fi

echo "▸ Installing into $DEST…"
mkdir -p "$DEST"
rm -rf "$DEST/$APP_NAME.app"
ditto "$ROOT/build/$APP_NAME.app" "$DEST/$APP_NAME.app"

echo "▸ Registering the app and its context-menu service…"
"$LSREGISTER" -u "$ROOT/build/$APP_NAME.app" 2>/dev/null || true # avoid a duplicate menu item
"$LSREGISTER" -f "$DEST/$APP_NAME.app"

# Explicitly enable the item in the context menu and the Services menu
defaults write pbs NSServicesStatus -dict-add \
    "local.slova.app - $SERVICE_TITLE - addWord" \
    '{ "enabled_context_menu" = 1; "enabled_services_menu" = 1; "presentation_modes" = { "ContextMenu" = 1; "ServicesMenu" = 1; "TouchBar" = 0; }; }'
/System/Library/CoreServices/pbs -flush || true
/System/Library/CoreServices/pbs -update || true

open "$DEST/$APP_NAME.app"

cat <<EOF

✓ Slova is installed and running — look for the book icon in the menu bar.

  ⌃⌥W  — add a word (picks up the selected word once Accessibility access is granted)
  ⌃⌥D  — open the dictionary
  Right-click a selected word → Services → "$SERVICE_TITLE"

If the context-menu item doesn't show up, restart the app you're right-clicking in,
or enable it in System Settings → Keyboard → Keyboard Shortcuts → Services → Text.
EOF
