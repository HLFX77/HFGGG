#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <bundle-id> [display-name] [version]"
  echo "Exemple: $0 com.moncompte.hlfxmasters \"HLFx Masters\" 1.0.0"
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE_ID="$1"
DISPLAY_NAME="${2:-HLFx Masters}"
VERSION="${3:-1.0.0}"

python3 "$ROOT_DIR/scripts/customize_bundle_id.py" \
  --bundle-id "$BUNDLE_ID" \
  --display-name "$DISPLAY_NAME" \
  --version "$VERSION"
