#!/usr/bin/env bash
set -euo pipefail

# Compile HLFx Masters for physical iOS devices (arm64) on macOS + Xcode
# and package IPAs compatible with ESign, TrollStore, AltStore, and Sideloadly.
# Optional environment variables:
#   BUNDLE_ID=com.custom.hlfxmasters
#   DISPLAY_NAME="HLFx Masters"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Erreur : macOS avec Xcode (xcodebuild) est requis pour compiler un vrai binaire iOS arm64."
  exit 1
fi

if [[ -n "${BUNDLE_ID:-}" ]]; then
  python3 "$ROOT_DIR/scripts/customize_bundle_id.py" \
    --bundle-id "$BUNDLE_ID" \
    ${DISPLAY_NAME:+--display-name "$DISPLAY_NAME"}
fi

DERIVED_DATA="$ROOT_DIR/build/DerivedData"
IPA_DIR="$ROOT_DIR/build/ipa"
PAYLOAD_DIR="$IPA_DIR/Payload"
UNSIGNED_IPA="$IPA_DIR/HLFxMasters-unsigned.ipa"
TROLLSTORE_IPA="$IPA_DIR/HLFxMasters-trollstore-adhoc.ipa"

rm -rf "$DERIVED_DATA" "$IPA_DIR"
mkdir -p "$PAYLOAD_DIR"

echo "[1/3] Compilation Release iphoneos (arm64)..."
xcodebuild build \
  -project HLFxMasters.xcodeproj \
  -scheme HLFxMasters \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  -derivedDataPath "$DERIVED_DATA" \
  ARCHS=arm64 \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""

APP_PATH="$DERIVED_DATA/Build/Products/Release-iphoneos/HLFxMasters.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Erreur : HLFxMasters.app introuvable à $APP_PATH"
  exit 1
fi

echo "[2/3] Empaquetage IPA non signé (AltStore / Sideloadly / ESign / TrollStore)..."
cp -R "$APP_PATH" "$PAYLOAD_DIR/"
rm -rf "$PAYLOAD_DIR/HLFxMasters.app/_CodeSignature"
(cd "$IPA_DIR" && zip -qry "$(basename "$UNSIGNED_IPA")" Payload)

echo "[3/3] Préparation IPA ad-hoc / ldid pour TrollStore..."
if command -v ldid >/dev/null 2>&1; then
  ldid -S "$PAYLOAD_DIR/HLFxMasters.app/HLFxMasters"
else
  codesign --force --deep --sign - "$PAYLOAD_DIR/HLFxMasters.app"
fi
(cd "$IPA_DIR" && zip -qry "$(basename "$TROLLSTORE_IPA")" Payload)
rm -rf "$PAYLOAD_DIR"

echo "Succès ! Fichiers IPA générés :"
ls -lh "$IPA_DIR"
