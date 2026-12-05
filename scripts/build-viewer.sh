#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/viewer"

if [ ! -d node_modules ]; then
  npm install
fi
npm run build

rm -rf "$ROOT/ios/AssemView/Resources/viewer"
mkdir -p "$ROOT/ios/AssemView/Resources"
cp -R "$ROOT/viewer/dist" "$ROOT/ios/AssemView/Resources/viewer"
echo "viewer -> ios/AssemView/Resources/viewer"
