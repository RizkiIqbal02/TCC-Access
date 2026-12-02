#!/bin/zsh
# Build "TCC • Access.app" into ./build. Usage: ./build.sh [install]
set -euo pipefail
cd "${0:A:h}"
APP="build/TCC • Access.app"
rm -rf build && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -swift-version 5 -parse-as-library Sources/*.swift -o "$APP/Contents/MacOS/TCCAccess"
cp Resources/Info.plist "$APP/Contents/Info.plist"

swift tools/make_icon.swift build/icon.iconset
iconutil -c icns build/icon.iconset -o "$APP/Contents/Resources/TCCAccess.icns"
rm -rf build/icon.iconset

codesign -f -s - --entitlements Resources/App.entitlements "$APP"
echo "Built: $APP"

if [[ "${1:-}" == "install" ]]; then
  rm -rf "/Applications/TCC • Access.app"
  cp -R "$APP" /Applications/
  echo "Installed to /Applications"
fi
