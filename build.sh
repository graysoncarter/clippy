#!/bin/bash
# Builds Clippy.app into ./build. Run with --install to copy it to /Applications and launch it.
set -euo pipefail
cd "$(dirname "$0")"
APP=build/Clippy.app
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -O -swift-version 5 -target arm64-apple-macos14.0 Sources/*.swift -o "$APP/Contents/MacOS/Clippy"
cp Info.plist "$APP/Contents/"
[ -f AppIcon.icns ] && cp AppIcon.icns "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
echo "Built $APP"

if [ "${1:-}" = "--install" ]; then
  pkill -x Clippy 2>/dev/null && sleep 0.5 || true
  rm -rf /Applications/Clippy.app
  cp -R "$APP" /Applications/
  open /Applications/Clippy.app
  echo "Installed to /Applications/Clippy.app and launched"
fi
