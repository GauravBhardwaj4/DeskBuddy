#!/bin/bash
# Builds a universal (Apple Silicon + Intel) DeskBuddy.app into ./dist
set -euo pipefail
cd "$(dirname "$0")/.."

echo "▶ Building release (arm64 + x86_64)…"
swift build -c release --arch arm64 --arch x86_64
BIN_DIR="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

APP="dist/DeskBuddy.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/DeskBuddy" "$APP/Contents/MacOS/DeskBuddy"
cp Scripts/Info.plist "$APP/Contents/Info.plist"

# Ad-hoc signature so Gatekeeper lets a locally built app run. For distribution to
# other people, replace "-" with your Developer ID identity and notarize (see README).
codesign --force --deep --sign - "$APP"
echo "✔ Built $APP"
