#!/bin/bash
# Builds Bartab.app (Apple Silicon + Intel) into build/, installs it to ~/Applications, and zips it
# into dist/Bartab.zip for sharing. Needs only the Command Line Tools.
#   ./build.sh          build, install, zip
#   ./build.sh --fast   this Mac's architecture only, no zip
set -euo pipefail
cd "$(dirname "$0")"
VERSION="0.1.0"
FLAGS=(-O -swift-version 5 -framework WebKit -framework MediaPlayer -framework ServiceManagement -framework SwiftUI)

mkdir -p build dist
if [ "${1:-}" = "--fast" ]; then
  swiftc "${FLAGS[@]}" -target arm64-apple-macos14.0 Sources/*.swift -o build/Bartab
else
  swiftc "${FLAGS[@]}" -target arm64-apple-macos14.0 Sources/*.swift -o build/Bartab-arm64
  swiftc "${FLAGS[@]}" -target x86_64-apple-macos14.0 Sources/*.swift -o build/Bartab-x86_64
  lipo -create build/Bartab-arm64 build/Bartab-x86_64 -output build/Bartab
fi

APP="build/Bartab.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp build/Bartab "$APP/Contents/MacOS/Bartab"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>me.mnsh.bartab</string>
  <key>CFBundleName</key><string>Bartab</string>
  <key>CFBundleDisplayName</key><string>Bartab</string>
  <key>CFBundleExecutable</key><string>Bartab</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>Pin any website to the menu bar.</string>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"

pkill -x Bartab 2>/dev/null || true
rm -rf "$HOME/Applications/Bartab.app"
cp -R "$APP" "$HOME/Applications/Bartab.app"
echo "installed ~/Applications/Bartab.app"

if [ "${1:-}" != "--fast" ]; then
  rm -f dist/Bartab.zip
  ditto -c -k --keepParent "$APP" dist/Bartab.zip
  cp dist/Bartab.zip site/Bartab.zip   # the site's download button links here
  echo "zipped dist/Bartab.zip ($(du -h dist/Bartab.zip | cut -f1)), copied to site/"
fi
