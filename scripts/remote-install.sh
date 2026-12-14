#!/usr/bin/env bash
# One-line installer for Slova: downloads the latest GitHub release and installs it.
#
#   curl -fsSL https://raw.githubusercontent.com/nazarkhatsko/slova.app/main/scripts/remote-install.sh | bash
#
# Options (environment variables):
#   SLOVA_VERSION=v1.2.0   install a specific release instead of the latest
#   SLOVA_DEST=/Applications  install location (default: ~/Applications)
#   SLOVA_REPO=owner/repo  install from a fork
#   SLOVA_ZIP_URL=…        install from a specific .zip URL (e.g. file:// for testing)
set -euo pipefail

REPO="${SLOVA_REPO:-nazarkhatsko/slova.app}"
VERSION="${SLOVA_VERSION:-latest}"
DEST="${SLOVA_DEST:-$HOME/Applications}"
APP_NAME="Slova"
SERVICE_TITLE="Add to Slova Dictionary"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

info() { printf '\033[1;35m▸\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m✗ %s\033[0m\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || fail "Slova runs on macOS only."
MAJOR="$(sw_vers -productVersion | cut -d. -f1)"
(( MAJOR >= 15 )) || fail "Slova needs macOS 15 or later (you have $(sw_vers -productVersion))."

if [[ "$VERSION" == "latest" ]]; then
    API="https://api.github.com/repos/$REPO/releases/latest"
else
    API="https://api.github.com/repos/$REPO/releases/tags/$VERSION"
fi

URL="${SLOVA_ZIP_URL:-}"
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
# The app used to be called "Slovo": remove the old copy (its dictionary is migrated on first launch).
LEGACY="Slo""vo"
pkill -x "$LEGACY" 2>/dev/null || true
"$LSREGISTER" -u "$DEST/$LEGACY.app" 2>/dev/null || true
rm -rf "$DEST/$LEGACY.app" 2>/dev/null || true
mkdir -p "$DEST"
rm -rf "$DEST/$APP_NAME.app"
ditto "$TMP/$APP_NAME.app" "$DEST/$APP_NAME.app"
# The build is not notarized — clear the quarantine flag so Gatekeeper doesn't block it.
xattr -dr com.apple.quarantine "$DEST/$APP_NAME.app" 2>/dev/null || true

info "Registering the context-menu service…"
"$LSREGISTER" -f "$DEST/$APP_NAME.app"
defaults write pbs NSServicesStatus -dict-add \
    "local.slova.app - $SERVICE_TITLE - addWord" \
    '{ "enabled_context_menu" = 1; "enabled_services_menu" = 1; "presentation_modes" = { "ContextMenu" = 1; "ServicesMenu" = 1; "TouchBar" = 0; }; }'
/System/Library/CoreServices/pbs -flush >/dev/null 2>&1 || true
/System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true

open "$DEST/$APP_NAME.app"

cat <<EOF

✓ Slova is installed and running — look for the book icon in the menu bar.

  ⌃⌥W  add a word (grant Accessibility access to pick up the selected word)
  ⌃⌥D  open the dictionary
  Right-click a selected word → Services → "$SERVICE_TITLE"

To update, run the same command again. To uninstall:
  rm -rf "$DEST/$APP_NAME.app"
EOF
