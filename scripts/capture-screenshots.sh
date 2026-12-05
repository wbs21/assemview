#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/docs/screenshots"
APP="$ROOT/.build/ios/Build/Products/Debug-iphonesimulator/AssemView.app"
PHONE="${PHONE_DEVICE:-iPhone 18 Pro Max}"
IPAD="${IPAD_DEVICE:-iPad Pro 13-inch (M5)}"
BUNDLE="com.assemview.app"

if [ ! -d "$APP" ]; then
  echo "Missing simulator app at $APP; run ./scripts/build-ios.sh first." >&2
  exit 1
fi

mkdir -p "$OUT"

boot_device() {
  local name="$1"
  local line udid state
  line="$(xcrun simctl list devices available | grep -F "$name (" | head -1 || true)"
  if [ -z "$line" ]; then
    echo "Cannot find simulator: $name" >&2
    exit 1
  fi
  udid="$(printf '%s' "$line" | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')"
  state="$(printf '%s' "$line" | sed -E 's/.*\(([A-Za-z]+)\).*/\1/')"
  if [ "$state" != "Booted" ]; then
    xcrun simctl boot "$udid" >/dev/null 2>&1 || true
    xcrun simctl bootstatus "$udid" -b >/dev/null
  fi
  xcrun simctl ui "$udid" appearance dark >/dev/null 2>&1 || true
  echo "$udid"
}

capture() {
  local udid="$1" name="$2" wait="$3"; shift 3
  xcrun simctl install "$udid" "$APP"
  xcrun simctl launch --terminate-running-process "$udid" "$BUNDLE" \
    -AppleLanguages "(en)" -AppleLocale en_US "$@" >/dev/null
  sleep "$wait"
  xcrun simctl io "$udid" screenshot "$OUT/$name.png" >/dev/null
  echo "wrote $OUT/$name.png"
}

capture_zh() {
  local udid="$1" name="$2" wait="$3"; shift 3
  xcrun simctl install "$udid" "$APP"
  xcrun simctl launch --terminate-running-process "$udid" "$BUNDLE" \
    -AppleLanguages "(zh-Hans)" -AppleLocale zh_CN "$@" >/dev/null
  sleep "$wait"
  xcrun simctl io "$udid" screenshot "$OUT/$name.png" >/dev/null
  echo "wrote $OUT/$name.png"
}

PHONE_UDID="$(boot_device "$PHONE")"
IPAD_UDID="$(boot_device "$IPAD")"

capture "$PHONE_UDID" "en-iphone-measure" 16 -OpenSample -TestEdgeAngle
capture "$PHONE_UDID" "en-iphone-section" 17 -OpenSample -DemoSectionProfile
capture "$PHONE_UDID" "en-iphone-history" 18 -OpenSample -TestVertex -TestEdge -OpenHistory
capture "$IPAD_UDID" "en-ipad-tree" 16 -OpenSample -TestVertex
capture_zh "$PHONE_UDID" "zh-iphone-measure" 16 -OpenSample -TestEdgeAngle

echo "Screenshots written to $OUT"
