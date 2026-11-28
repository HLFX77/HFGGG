#!/usr/bin/env bash
set -euo pipefail

# Build, unit-test, archive, and export a signed HLFxMasters.ipa on macOS with Xcode.
# Usage:
#   TEAM_ID=YOUR_APPLE_TEAM_ID ./scripts/build_ipa.sh
# Optional overrides:
#   BUNDLE_ID=com.yourname.hlfxmasters
#   DISPLAY_NAME="HLFx Masters"
#   EXPORT_METHOD=ad-hoc   # ad-hoc, development, enterprise, app-store (for Apple Configurator use ad-hoc or enterprise)

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Erreur : ce script nécessite macOS avec Xcode (xcodebuild)."
  exit 1
fi

TEAM_ID="${TEAM_ID:-}"
EXPORT_METHOD="${EXPORT_METHOD:-ad-hoc}"
BUILD_DIR="$ROOT_DIR/build"
ARCHIVE_PATH="$BUILD_DIR/HLFxMasters.xcarchive"
IPA_OUTPUT_DIR="$BUILD_DIR/ipa"
EXPORT_PLIST="$BUILD_DIR/ExportOptions.generated.plist"

mkdir -p "$BUILD_DIR" "$IPA_OUTPUT_DIR"

if [[ -n "${BUNDLE_ID:-}" ]]; then
  python3 "$ROOT_DIR/scripts/customize_bundle_id.py" \
    --bundle-id "$BUNDLE_ID" \
    ${DISPLAY_NAME:+--display-name "$DISPLAY_NAME"}
fi

if command -v xcodegen >/dev/null 2>&1; then
  echo "[1/4] Régénération du projet Xcode via XcodeGen..."
  xcodegen generate
else
  echo "[1/4] Utilisation du projet HLFxMasters.xcodeproj existant..."
fi

echo "[2/4] Exécution des tests unitaires sur simulateur iOS..."
SIM_ID=$(xcrun simctl list devices available iPhone -j | python3 -c "import json,sys; d=json.load(sys.stdin)['devices']; print(next((x['udid'] for k in sorted(d.keys(), reverse=True) for x in d[k] if x.get('isAvailable') and 'iPhone' in x.get('name','')), ''))")
if [[ -n "$SIM_ID" ]]; then
  xcodebuild test \
    -project HLFxMasters.xcodeproj \
    -scheme HLFxMasters \
    -destination "platform=iOS Simulator,id=$SIM_ID" \
    CODE_SIGNING_ALLOWED=NO
else
  echo "Aucun simulateur iPhone trouvé, étape de test ignorée."
fi

if [[ -z "$TEAM_ID" ]]; then
  echo "[3/4] Aucun TEAM_ID fourni : création des IPA unsigned + ad-hoc..."
  chmod +x "$ROOT_DIR/scripts/package_unsigned_ipa.sh"
  "$ROOT_DIR/scripts/package_unsigned_ipa.sh"
  exit 0
fi

cat > "$EXPORT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>compileBitcode</key>
	<false/>
	<key>method</key>
	<string>${EXPORT_METHOD}</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>stripSwiftSymbols</key>
	<true/>
	<key>teamID</key>
	<string>${TEAM_ID}</string>
	<key>thinning</key>
	<string>&lt;none&gt;</string>
</dict>
</plist>
EOF

echo "[3/4] Archivage Release iOS (arm64, Team: $TEAM_ID)..."
xcodebuild archive \
  -project HLFxMasters.xcodeproj \
  -scheme HLFxMasters \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE_PATH" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  -allowProvisioningUpdates

echo "[4/4] Export du fichier IPA signé ($EXPORT_METHOD)..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -exportPath "$IPA_OUTPUT_DIR" \
  -allowProvisioningUpdates

echo "Succès : IPA signé généré dans $IPA_OUTPUT_DIR"
ls -lh "$IPA_OUTPUT_DIR"
