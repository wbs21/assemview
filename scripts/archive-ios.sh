#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEAM="${DEVELOPMENT_TEAM:-}"
METHOD="${EXPORT_METHOD:-app-store-connect}"

if [ -z "$TEAM" ]; then
  cat >&2 <<MSG
Set DEVELOPMENT_TEAM to your Apple Developer team ID, for example:
  DEVELOPMENT_TEAM=ABCDE12345 ./scripts/archive-ios.sh
MSG
  exit 1
fi

command -v xcodegen >/dev/null 2>&1 || {
  echo "xcodegen is required: brew install xcodegen" >&2
  exit 1
}

if [ ! -d "$ROOT/core/AssemViewOCCT.xcframework" ]; then
  echo "Missing core/AssemViewOCCT.xcframework; run ./scripts/build-occt-ios.sh first." >&2
  exit 1
fi

"$ROOT/scripts/build-viewer.sh"

cd "$ROOT/ios"
xcodegen generate

ARCHIVE="$ROOT/.build/AssemView.xcarchive"
EXPORT_DIR="$ROOT/.build/export"

xcodebuild archive \
  -project AssemView.xcodeproj \
  -scheme AssemView \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE" \
  DEVELOPMENT_TEAM="$TEAM" \
  -allowProvisioningUpdates

mkdir -p "$EXPORT_DIR"
cat > "$ROOT/.build/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>$METHOD</string>
    <key>teamID</key>
    <string>$TEAM</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>uploadSymbols</key>
    <true/>
    <key>destination</key>
    <string>export</string>
</dict>
</plist>
PLIST

xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$ROOT/.build/ExportOptions.plist" \
  -allowProvisioningUpdates

echo "Archive: $ARCHIVE"
echo "Export:  $EXPORT_DIR"
echo "Upload the IPA with Xcode Organizer or Transporter."
