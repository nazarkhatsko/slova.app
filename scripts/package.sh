#!/usr/bin/env bash
# Builds Slova.app and packs it for distribution into build/dist/:
#   Slova-<version>.zip  — used by the one-line installer (scripts/remote-install.sh)
#   Slova-<version>.dmg  — drag-and-drop disk image
#   SHA256SUMS.txt       — checksums
# Accepts the same variables as build.sh (VERSION, ARCHS, SIGN_IDENTITY, …).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Slova"
VERSION="${VERSION:-1.0.0}"
export VERSION

"$ROOT/scripts/build.sh"

DIST="$ROOT/build/dist"
APP="$ROOT/build/$APP_NAME.app"
ZIP="$DIST/$APP_NAME-$VERSION.zip"
DMG="$DIST/$APP_NAME-$VERSION.dmg"

rm -rf "$DIST"
mkdir -p "$DIST"

echo "▸ Creating $(basename "$ZIP")…"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

echo "▸ Creating $(basename "$DMG")…"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
ditto "$APP" "$STAGING/$APP_NAME.app"
ln -s /Applications "$STAGING/Applications"
hdiutil create -quiet -volname "$APP_NAME $VERSION" -srcfolder "$STAGING" -fs HFS+ -format UDZO -ov "$DMG"

echo "▸ Checksums…"
(cd "$DIST" && shasum -a 256 "$(basename "$ZIP")" "$(basename "$DMG")" > SHA256SUMS.txt)

echo "✓ Packages ready in $DIST:"
ls -lh "$DIST" | tail -n +2
