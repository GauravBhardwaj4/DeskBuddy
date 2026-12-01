#!/bin/bash
# Packages dist/DeskBuddy.app into dist/DeskBuddy.dmg (run build_app.sh first).
set -euo pipefail
cd "$(dirname "$0")/.."
[ -d dist/DeskBuddy.app ] || { echo "Run Scripts/build_app.sh first"; exit 1; }

STAGE="dist/dmg-stage"
rm -rf "$STAGE" dist/DeskBuddy.dmg
mkdir -p "$STAGE"
cp -R dist/DeskBuddy.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "DeskBuddy" -srcfolder "$STAGE" -ov -format UDZO dist/DeskBuddy.dmg
rm -rf "$STAGE"
echo "✔ Created dist/DeskBuddy.dmg"
