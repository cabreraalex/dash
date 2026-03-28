#!/bin/bash
set -euo pipefail

APP_NAME="GitHubDash"
BUILD_DIR=".build/release"
APP_BUNDLE="$APP_NAME.app"

echo "Building release..."
swift build -c release

echo "Creating app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

echo "Signing ad-hoc with entitlements..."
codesign --force --sign - --entitlements "Resources/GitHubDash.entitlements" "$APP_BUNDLE"

echo ""
echo "Done! Run with:"
echo "  open $APP_BUNDLE"
echo ""
echo "Or install to Applications:"
echo "  cp -r $APP_BUNDLE /Applications/"
