#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="Screen Khan.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" Icon.iconset
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" Icon.png --out "Icon.iconset/icon${n}x${n}.png" >/dev/null
  sips -z "$((n*2))" "$((n*2))" Icon.png --out "Icon.iconset/icon${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns Icon.iconset -o "$app/Contents/Resources/Icon.icns"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ScreenKhan</string>
<key>CFBundleIdentifier</key><string>au.com.itgalaxy.screenkhan</string>
<key>CFBundleName</key><string>Screen Khan</string>
<key>CFBundleShortVersionString</key><string>2.5</string>
<key>CFBundleVersion</key><string>25</string>
<key>CFBundleIconFile</key><string>Icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSMicrophoneUsageDescription</key><string>Include microphone audio when enabled for a recording.</string>
</dict></plist>
PLIST
for cpu in arm64 x86_64; do
 xcrun swiftc -swift-version 5 -O -target "$cpu-apple-macos13.0" main.swift -o "$cpu"
done
lipo -create arm64 x86_64 -output "$app/Contents/MacOS/ScreenKhan"
plutil -lint "$app/Contents/Info.plist"
codesign -s - -f "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" ScreenKhan-macOS-2.5.zip
