#!/bin/bash
# Install and build Klick.app to /Applications
set -e
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NATIVE_DIR="$PROJECT_DIR"
DEST_APP="/Applications/Klick.app"

echo "Building release binary..."
cd "$NATIVE_DIR"
swift build -c release

echo "Installing to $DEST_APP..."
pkill -x Klick || true

# Prepare bundle structure
mkdir -p "$DEST_APP/Contents/MacOS"
mkdir -p "$DEST_APP/Contents/Resources"

cp "$NATIVE_DIR/.build/release/Klick" "$DEST_APP/Contents/MacOS/Klick"
cp "$NATIVE_DIR/AppIcon.icns" "$DEST_APP/Contents/Resources/AppIcon.icns"
# Replace the sounds folder entirely so sounds removed from the repo don't linger.
rm -rf "$DEST_APP/Contents/Resources/sounds"
cp -R "$NATIVE_DIR/sounds" "$DEST_APP/Contents/Resources/"

cat << 'PLIST' > "$DEST_APP/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Klick</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.klick.mac</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Klick</string>
    <key>CFBundleDisplayName</key>
    <string>Klick</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

xattr -cr "$DEST_APP"
codesign --force --deep --sign - --requirements '=designated => identifier "com.klick.mac"' "$DEST_APP"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST_APP"

echo "Klick.app successfully installed in /Applications!"
