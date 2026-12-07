#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/OCCT-8_0_2"
ARCHIVE="${OCCT_ARCHIVE:-$ROOT/OCCT-8_0_2.zip}"
EXPECTED_SHA256="ab834000f0b4c39979a1a0312179d03f43bd4477c40cb6e275b9cf0170552916"
URL="${OCCT_SOURCE_URL:-}"

if [ -f "$DEST/CMakeLists.txt" ] && [ -f "$DEST/LICENSE_LGPL_21.txt" ]; then
  echo "OCCT source already present: $DEST"
  exit 0
fi

if [ -e "$DEST" ]; then
  echo "OCCT source directory exists but is incomplete: $DEST" >&2
  echo "Remove it manually after preserving any local changes, then rerun." >&2
  exit 1
fi

if [ ! -f "$ARCHIVE" ] && [ -n "$URL" ]; then
  echo "Downloading OCCT 8.0.2 from $URL"
  curl --fail --location --retry 3 --output "$ARCHIVE" "$URL"
fi

if [ ! -f "$ARCHIVE" ]; then
  cat >&2 <<MSG
Missing OCCT 8.0.2 source archive: $ARCHIVE

Download the official OCCT 8.0.2 source ZIP from:
  https://dev.opencascade.org/release/8.0.2

Expected SHA-256:
  $EXPECTED_SHA256

Then save it as:
  $ARCHIVE

Or provide a mirror:
  OCCT_SOURCE_URL=https://example.invalid/OCCT-8_0_2.zip ./scripts/bootstrap-occt.sh
MSG
  exit 1
fi

ACTUAL_SHA256="$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')"
if [ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]; then
  echo "OCCT archive checksum mismatch." >&2
  echo "Expected: $EXPECTED_SHA256" >&2
  echo "Actual:   $ACTUAL_SHA256" >&2
  exit 1
fi

unzip -q "$ARCHIVE" -d "$ROOT"

if [ ! -f "$DEST/CMakeLists.txt" ] || [ ! -f "$DEST/LICENSE_LGPL_21.txt" ]; then
  echo "OCCT extraction did not produce the expected source tree: $DEST" >&2
  exit 1
fi

echo "OCCT source ready: $DEST"
