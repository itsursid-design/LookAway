#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

echo "Building LookAway (release)..."
APP_DIR="LookAway.app"
TMP_DIR="LookAway.app.tmp"
rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR/Contents/MacOS"
mkdir -p "$TMP_DIR/Contents/Resources"
mkdir -p /tmp/lookaway-module-cache

swiftc -O -whole-module-optimization \
    -target arm64-apple-macosx14.0 \
    -module-cache-path /tmp/lookaway-module-cache \
    -parse-as-library \
    Sources/LookAway/*.swift \
    -o "$TMP_DIR/Contents/MacOS/LookAway"

strip -x "$TMP_DIR/Contents/MacOS/LookAway"

if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "$TMP_DIR/Contents/Resources/AppIcon.icns"
fi

cat > "$TMP_DIR/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>LookAway</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.siddharthkumar.LookAway</string>
    <key>CFBundleName</key>
    <string>LookAway</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>2.0</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>CFBundleGetInfoString</key>
    <string>© 2027 Siddharth Kumar</string>
    <key>NSHumanReadableCopyright</key>
    <string>© 2027 Siddharth Kumar</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

# Re-apply a valid ad-hoc signature after strip -x (required on Apple Silicon / macOS Tahoe)
codesign --force --deep --sign - "$TMP_DIR" >/dev/null

rm -rf "$APP_DIR"
mv "$TMP_DIR" "$APP_DIR"
touch "$APP_DIR"

echo "Built $APP_DIR successfully!"
