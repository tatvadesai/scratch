#!/bin/bash
set -e

APP_NAME="Scratch"
BUNDLE_ID="com.tatvadesai.scratch"
DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$DIR/.build/release"
APP_BUNDLE="$DIR/$APP_NAME.app"

echo "→ Building release binary..."
cd "$DIR"
swift build -c release 2>&1

echo "→ Assembling $APP_NAME.app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$DIR/Sources/Scratch/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# Copy app icon if it exists
if [ -f "$DIR/Sources/Scratch/Resources/AppIcon.icns" ]; then
    cp "$DIR/Sources/Scratch/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

echo "→ Removing quarantine attribute..."
xattr -d com.apple.quarantine "$APP_BUNDLE" 2>/dev/null || true

# Ad-hoc code sign so Gatekeeper allows it to run without App Store distribution
echo "→ Ad-hoc signing..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo ""
echo "✓ Built: $APP_BUNDLE"
echo ""
echo "To install: drag $APP_NAME.app to /Applications"
echo "To run now: open \"$APP_BUNDLE\""
