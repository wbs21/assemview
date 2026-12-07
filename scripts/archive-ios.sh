#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEAM="${DEVELOPMENT_TEAM:-}"
METHOD="${EXPORT_METHOD:-app-store-connect}"
BUILD_NUMBER="${BUILD_NUMBER:-$(date -u +%Y%m%d%H%M%S)}"

if [ -z "$TEAM" ]; then
  cat >&2 <<MSG
Set DEVELOPMENT_TEAM to your Apple Developer team ID, for example:
  DEVELOPMENT_TEAM=ABCDE12345 ./scripts/archive-ios.sh
MSG
  exit 1
fi

if ! [[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]]; then
  echo "BUILD_NUMBER must be a positive integer, got: $BUILD_NUMBER" >&2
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

SOURCE_MANIFEST="$ROOT/ios/AssemView/Resources/PrivacyInfo.xcprivacy"
SOURCE_INFO="$ROOT/ios/AssemView/Info.plist"
plutil -lint "$SOURCE_MANIFEST"
plutil -lint "$SOURCE_INFO"

"$ROOT/scripts/build-viewer.sh"

cd "$ROOT/ios"
xcodegen generate

ARCHIVE="$ROOT/.build/AssemView-$BUILD_NUMBER.xcarchive"
EXPORT_DIR="$ROOT/.build/export-$BUILD_NUMBER"
ARCHIVED_APP="$ARCHIVE/Products/Applications/AssemView.app"
ARCHIVED_MANIFEST="$ARCHIVED_APP/PrivacyInfo.xcprivacy"

xcodebuild archive \
  -project AssemView.xcodeproj \
  -scheme AssemView \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  DEVELOPMENT_TEAM="$TEAM" \
  -allowProvisioningUpdates

if [ ! -f "$ARCHIVED_MANIFEST" ]; then
  echo "Privacy manifest is missing from the archive: $ARCHIVED_MANIFEST" >&2
  exit 1
fi
plutil -lint "$ARCHIVED_MANIFEST"

ARCHIVED_BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$ARCHIVED_APP/Info.plist")"
if [ "$ARCHIVED_BUILD" != "$BUILD_NUMBER" ]; then
  echo "Unexpected archived CFBundleVersion: expected $BUILD_NUMBER, got $ARCHIVED_BUILD" >&2
  exit 1
fi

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

IPA="$(find "$EXPORT_DIR" -maxdepth 1 -name '*.ipa' -print -quit)"
if [ -z "$IPA" ]; then
  echo "No IPA was produced in $EXPORT_DIR" >&2
  exit 1
fi

IPA_MANIFEST="$ROOT/.build/AssemView-$BUILD_NUMBER-ipa-PrivacyInfo.xcprivacy"
unzip -p "$IPA" 'Payload/AssemView.app/PrivacyInfo.xcprivacy' > "$IPA_MANIFEST"
if [ ! -s "$IPA_MANIFEST" ]; then
  echo "Privacy manifest is missing from exported IPA: $IPA" >&2
  exit 1
fi
plutil -lint "$IPA_MANIFEST"

echo "Archive:      $ARCHIVE"
echo "Export:       $EXPORT_DIR"
echo "IPA:          $IPA"
echo "Build number: $BUILD_NUMBER"
echo "Privacy manifest linted in source, archive app, and exported IPA."
echo "Upload the IPA with Xcode Organizer or Transporter."
