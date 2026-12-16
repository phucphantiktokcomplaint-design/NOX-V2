#!/bin/bash
set -euo pipefail

# Copy the NOX unsigned IPA into the operator's iCloud Drive folder.
IPA="${1:?usage: scripts/export_ipa.sh <path-to-ipa>}"
DEST="$HOME/Library/Mobile Documents/com~apple~CloudDocs/项目开发/NOX"
OUTPUT="NOX-unsigned.ipa"

[[ -f "$IPA" ]] || { echo "IPA not found: $IPA" >&2; exit 1; }
unzip -Z1 "$IPA" | grep -q '^Payload/nox\.app/' || {
  echo "IPA does not contain Payload/nox.app: $IPA" >&2
  exit 1
}
mkdir -p "$DEST"
cp -f "$IPA" "$DEST/$OUTPUT"
echo "Copied: $DEST/$OUTPUT"
shasum -a 256 "$DEST/$OUTPUT"
