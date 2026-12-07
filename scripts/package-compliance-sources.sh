#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(awk '/MARKETING_VERSION:/ { gsub(/"/, "", $2); print $2; exit }' "$ROOT/ios/project.yml")"
OCCT_VERSION="8.0.2"
BUILD_NUMBER="${BUILD_NUMBER:-$(date -u +%Y%m%d%H%M%S)}"
OUT="${COMPLIANCE_OUTPUT_DIR:-$ROOT/.build/compliance}"
NAME="AssemView-$VERSION-$BUILD_NUMBER-sources"
ARCHIVE="$OUT/$NAME.tar.gz"

if [ ! -f "$ROOT/OCCT-8_0_2/CMakeLists.txt" ]; then
  "$ROOT/scripts/bootstrap-occt.sh"
fi

if [ ! -f "$ROOT/third_party/occt/LGPL-2.1.txt" ] || \
   [ ! -f "$ROOT/third_party/occt/OCCT_LGPL_EXCEPTION.txt" ]; then
  echo "Missing tracked OCCT license files under third_party/occt" >&2
  exit 1
fi

mkdir -p "$OUT"
cat > "$OUT/$NAME-README.txt" <<TXT
AssemView source and relinking package
Version: $VERSION
Build:   $BUILD_NUMBER

This archive contains:
- complete GPL-3.0-only AssemView source and reproducible iOS build scripts;
- the English and Simplified Chinese static website source;
- the OCCT $OCCT_VERSION source snapshot used for the build;
- AssemView GPL, OCCT LGPL-2.1, and exception texts;
- the Three.js viewer source and npm lockfile.

This archive is the preferred corresponding-source artifact for GPL compliance.

Build instructions are in README.md and ios/README.md. Recipients may replace
OCCT with a modified version, rebuild core/AssemViewOCCT.xcframework, and relink
the application with scripts/build-occt-ios.sh and scripts/build-ios.sh.
TXT

tar -czf "$ARCHIVE" \
  --exclude='.git' \
  --exclude='.build' \
  --exclude='viewer/node_modules' \
  --exclude='step' \
  --exclude='core/AssemViewOCCT.xcframework' \
  -C "$ROOT" \
  .nojekyll 404.html index.html support.html privacy.html licenses.html robots.txt sitemap.xml site zh \
  LICENSE NOTICE README.md CONTRIBUTING.md CLA.md GPL-SOURCE-OFFER.md THIRD-PARTY-NOTICES.md core docs ios scripts third_party viewer OCCT-8_0_2

shasum -a 256 "$ARCHIVE" > "$ARCHIVE.sha256"

echo "Compliance package: $ARCHIVE"
echo "Checksum:           $ARCHIVE.sha256"
