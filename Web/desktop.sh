#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
output="${1:-../DerivedData/Web/Desktop}"
icons=../Jiminy/Assets.xcassets/AppIcon.appiconset
mkdir -p "$output"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bundle="$tmp/Jiminy Web.app"
contents="$bundle/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources" "$tmp/Jiminy.iconset"
for size in 16 32 128 256 512; do
    cp "$icons/Mac$size.png" "$tmp/Jiminy.iconset/icon_${size}x${size}.png"
    cp "$icons/Mac$((size*2)).png" "$tmp/Jiminy.iconset/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$tmp/Jiminy.iconset" -o "$contents/Resources/Jiminy.icns"
cat > "$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Jiminy Web</string>
<key>CFBundleIdentifier</key><string>com.janisheck.Jiminy.WebLauncher</string>
<key>CFBundleExecutable</key><string>JiminyWeb</string>
<key>CFBundleIconFile</key><string>Jiminy.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
xcrun swiftc -O Launcher.swift -o "$contents/MacOS/JiminyWeb"
codesign --force --sign - "$bundle"
ditto "$bundle" "$output/Jiminy Web.app"
cp Jiminy.html "$output/Jiminy.html"
