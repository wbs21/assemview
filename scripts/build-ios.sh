#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DESTINATION="${1:-platform=iOS Simulator,name=iPhone 18 Pro}"

command -v xcodegen >/dev/null 2>&1 || {
  echo "xcodegen is required: brew install xcodegen" >&2
  exit 1
}

if [ ! -d "$ROOT/core/AssemViewOCCT.xcframework" ]; then
  echo "Missing core/AssemViewOCCT.xcframework" >&2
  echo "Run ./scripts/build-occt-ios.sh first." >&2
  exit 1
fi

"$ROOT/scripts/build-viewer.sh"

cd "$ROOT/ios"
xcodegen generate
xcodebuild \
  -project AssemView.xcodeproj \
  -scheme AssemView \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "$DESTINATION" \
  -derivedDataPath "$ROOT/.build/ios" \
  CODE_SIGNING_ALLOWED=NO \
  build
