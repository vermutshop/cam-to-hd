#!/bin/zsh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Cam to HD.app"
ZIP_NAME="Cam-to-HD-macOS.zip"
EXECUTABLE_NAME="CamToHD"
BUILD_DIR="$ROOT_DIR/.build/arm64-apple-macosx/release"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$APP_NAME"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICON_SOURCE="$ROOT_DIR/AppBundle/CamToHD-icon-source.png"
ICONSET_DIR="$ROOT_DIR/AppBundle/CamToHD.iconset"
ICON_FILE="$ROOT_DIR/AppBundle/CamToHD.icns"

echo "Building release binary..."
swift build -c release --package-path "$ROOT_DIR"

echo "Preparing app icon..."
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"
sips -z 16 16 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_16x16.png" >/dev/null
sips -z 32 32 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_16x16@2x.png" >/dev/null
sips -z 32 32 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_32x32.png" >/dev/null
sips -z 64 64 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_32x32@2x.png" >/dev/null
sips -z 128 128 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_128x128.png" >/dev/null
sips -z 256 256 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
sips -z 256 256 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_256x256.png" >/dev/null
sips -z 512 512 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
sips -z 512 512 "$ICON_SOURCE" --out "$ICONSET_DIR/icon_512x512.png" >/dev/null
cp "$ICON_SOURCE" "$ICONSET_DIR/icon_512x512@2x.png"
iconutil -c icns "$ICONSET_DIR" -o "$ICON_FILE"

echo "Creating app bundle..."
rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$ROOT_DIR/AppBundle/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ROOT_DIR/AppBundle/PkgInfo" "$CONTENTS_DIR/PkgInfo"
cp "$BUILD_DIR/$EXECUTABLE_NAME" "$MACOS_DIR/$EXECUTABLE_NAME"
cp "$ICON_FILE" "$RESOURCES_DIR/CamToHD.icns"

chmod +x "$MACOS_DIR/$EXECUTABLE_NAME"
xattr -cr "$APP_DIR"

echo "Signing app bundle..."
codesign --force --deep --sign - "$APP_DIR"

echo "Creating download ZIP..."
rm -f "$DIST_DIR/$ZIP_NAME"
ditto -c -k --keepParent "$APP_DIR" "$DIST_DIR/$ZIP_NAME"

echo
echo "App ready at:"
echo "$APP_DIR"
echo "$DIST_DIR/$ZIP_NAME"
