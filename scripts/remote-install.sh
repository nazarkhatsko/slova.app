#!/usr/bin/env bash
# One-line installer for Slovo: downloads the latest GitHub release and installs it.
#
#   curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/Slovo/main/scripts/remote-install.sh | bash
#
# Options (environment variables):
#   SLOVO_VERSION=v1.2.0   install a specific release instead of the latest
#   SLOVO_DEST=/Applications  install location (default: ~/Applications)
#   SLOVO_REPO=owner/repo  install from a fork
#   SLOVO_ZIP_URL=…        install from a specific .zip URL (e.g. file:// for testing)
set -euo pipefail

REPO="${SLOVO_REPO:-nazarkhatsko/Slovo}"
VERSION="${SLOVO_VERSION:-latest}"
DEST="${SLOVO_DEST:-$HOME/Applications}"
APP_NAME="Slovo"
SERVICE_TITLE="Add to Slovo Dictionary"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

info() { printf '\033[1;35m▸\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m✗ %s\033[0m\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || fail "Slovo runs on macOS only."
MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
(( MAJOR >= 15 )) || fail "Slovo needs macOS 15 or later (you have $(sw_vers -productVersion))."

if [[ "$VERSION" == "latest" ]]; then
    API="https://api.github.com/repos/$REPO/releases/latest"
else
    API="https://api.github.com/repos/$REPO/releases/tags/$VERSION"
fi

URL="${SLOVO_ZIP_URL:-}"
if [[ -z "$URL" ]]; then
    info "Looking up the $VERSION release of $REPO…"
    URL="$(curl -fsSL "$API" | grep -o '"browser_download_url": *"[^"]*\.zip"' | head -n1 | sed -E 's/.*"(https[^"]+)"/\1/')" \
        || fail "Couldn't reach GitHub."
fi
[[ -n "$URL" ]] || fail "No .zip asset found in the $VERSION release of $REPO."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

info "Downloading $(basename "$URL")…"
curl -fL --progress-bar "$URL" -o "$TMP/$APP_NAME.zip"
ditto -x -k "$TMP/$APP_NAME.zip" "$TMP"
[[ -d "$TMP/$APP_NAME.app" ]] || fail "The archive doesn't contain $APP_NAME.app."

info "Installing into $DEST…"
pkill -x "$APP_NAME" 2>/dev/null && sleep 0.5 || true
mkdir -p "$DEST"
rm -rf "$DEST/$APP_NAME.app"
ditto "$TMP/$APP_NAME.app" "$DEST/$APP_NAME.app"
# The build is not notarized — clear the quarantine flag so Gatekeeper doesn't block it.
xattr -dr com.apple.quarantine "$DEST/$APP_NAME.app" 2>/dev/null || true

info "Registering the context-menu service…"
"$LSREGISTER" -f "$DEST/$APP_NAME.app"
defaults write pbs NSServicesStatus -dict-add \
    "local.slovo.app - $SERVICE_TITLE - addWord" \
    '{ "enabled_context_menu" = 1; "enabled_services_menu" = 1; "presentation_modes" = { "ContextMenu" = 1; "ServicesMenu" = 1; "TouchBar" = 0; }; }'
/System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
/System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true

open "$DEST/$APP_NAME.app"

cat <<EOF

✓ Slovo is installed and running — look for the book icon in the menu bar.

  ⌃⌥W  add a word (grant Accessibility access to pick up the selected word)
  ⌃⌥D  open the dictionary
  Right-click a selected word → Services → "$SERVICE_TITLE"

To update, run the same command again. To uninstall:
  rm -rf "$DEST/$APP_NAME.app"
EOF
