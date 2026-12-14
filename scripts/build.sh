#!/usr/bin/env bash
# Builds Slova.app into the build/ folder.
#   CONFIG=debug ./scripts/build.sh             — debug build
#   SIGN_IDENTITY="Developer ID Application: …" — sign with your own certificate (ad-hoc by default)
#   VERSION=1.2.0 ./scripts/build.sh            — app version
#   ARCHS="arm64 x86_64" ./scripts/build.sh     — universal binary (needs full Xcode)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Slova"
CONFIG="${CONFIG:-release}"
VERSION="${VERSION:-1.0.0}"
BUILD_NUMBER="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
OUT="$ROOT/build"
APP="$OUT/$APP_NAME.app"

cd "$ROOT"

echo "▸ Compiling Swift ($CONFIG)…"
ARCH_ARGS=()
for arch in ${ARCHS:-}; do ARCH_ARGS+=(--arch "$arch"); done
swift build -c "$CONFIG" ${ARCH_ARGS[@]+"${ARCH_ARGS[@]}"}
BIN_DIR="$(swift build -c "$CONFIG" ${ARCH_ARGS[@]+"${ARCH_ARGS[@]}"} --show-bin-path)"

echo "▸ App icon…"
ICNS="$OUT/AppIcon.icns"
if [[ ! -f "$ICNS" || "$ROOT/scripts/make_icon.swift" -nt "$ICNS" ]]; then
    mkdir -p "$OUT"
    rm -rf "$OUT/AppIcon.iconset"
    swift "$ROOT/scripts/make_icon.swift" "$OUT/AppIcon.iconset"
    iconutil -c icns "$OUT/AppIcon.iconset" -o "$ICNS"
fi

echo "▸ Packaging $APP_NAME.app…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ICNS" "$APP/Contents/Resources/AppIcon.icns"
for lproj in "$ROOT"/Resources/*.lproj; do
    cp -R "$lproj" "$APP/Contents/Resources/"
done
printf 'APPL????' > "$APP/Contents/PkgInfo"

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP/Contents/Info.plist"

echo "▸ Signing ($([[ "$SIGN_IDENTITY" == "-" ]] && echo ad-hoc || echo "$SIGN_IDENTITY"))…"
if [[ "$SIGN_IDENTITY" == "-" ]]; then
    # A stable designated requirement, so macOS keeps the Accessibility permission across rebuilds.
    codesign --force --options runtime --timestamp=none --sign - \
        --requirements '=designated => identifier "local.slova.app"' "$APP"
else
    codesign --force --options runtime --timestamp=none --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --strict "$APP"

echo "✓ Done: $APP"
