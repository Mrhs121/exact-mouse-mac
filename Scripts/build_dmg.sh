#!/usr/bin/env bash
set -euo pipefail

APP_PATH="${1:-build/ExactMouse.app}"
OUT_DMG="${2:-dist/ExactMouse.dmg}"
VOLUME_NAME="${3:-ExactMouse}"

if [[ ! -d "$APP_PATH" ]]; then
    echo "Error: App bundle not found at $APP_PATH" >&2
    exit 1
fi

OUT_DIR="$(dirname "$OUT_DMG")"
mkdir -p "$OUT_DIR"

STAGING_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "$STAGING_DIR"
}
trap cleanup EXIT

cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

rm -f "$OUT_DMG" "${OUT_DMG}.sha256"

hdiutil create \
    -volname "$VOLUME_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$OUT_DMG"

(
    cd "$OUT_DIR"
    DMG_BASENAME="$(basename "$OUT_DMG")"
    shasum -a 256 "$DMG_BASENAME" > "${DMG_BASENAME}.sha256"
)

echo "Created DMG: $OUT_DMG"
cat "${OUT_DMG}.sha256"
