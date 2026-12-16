#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
plutil -lint "$ROOT/source/NOX/Info.plist"
plutil -lint "$ROOT/source/NOX.xcodeproj/project.pbxproj"
grep -q 'com.phucphan.nox' "$ROOT/source/NOX/Info.plist"
grep -q 'PRODUCT_NAME = nox' "$ROOT/source/NOX.xcodeproj/project.pbxproj"
grep -q 'NOX' "$ROOT/source/NOX.xcodeproj/xcshareddata/xcschemes/NOX.xcscheme"
if grep -RIE 'ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}' "$ROOT"; then echo 'Credential pattern detected' >&2; exit 1; fi
printf 'Static checks passed.\n'
