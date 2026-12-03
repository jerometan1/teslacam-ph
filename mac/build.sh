#!/bin/bash
# Builds "TeslaCam PH.app" next to this script and copies it to /Applications.
# Needs Xcode Command Line Tools (run: xcode-select --install) — full Xcode not required.
set -euo pipefail
cd "$(dirname "$0")"
WEB=".."   # the web app at the top of the repo is the app's page

APP="TeslaCam PH.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "Compiling…"
swiftc -O -swift-version 5 main.swift \
  -o "$APP/Contents/MacOS/TeslaCamPH" \
  -framework Cocoa -framework WebKit

cp Info.plist "$APP/Contents/"
cp "$WEB/index.html" "$WEB/leaflet.js" AppIcon.icns "$APP/Contents/Resources/"

xattr -cr "$APP" 2>/dev/null || true
codesign --force --deep --sign - "$APP"

rm -rf "/Applications/$APP"
cp -R "$APP" /Applications/
echo "Done: /Applications/$APP"
open "/Applications/$APP"
