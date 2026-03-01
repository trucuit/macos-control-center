#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MIN_MACOS="${MIN_MACOS:-13.0}"
TRIPLE="arm64-apple-macosx${MIN_MACOS}"
DIST_DIR="$ROOT_DIR/dist/arm64"
APP_NAME="MacOSControlCenter.app"
APP_PATH="$DIST_DIR/$APP_NAME"

cd "$ROOT_DIR"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This build script requires macOS."
  exit 1
fi

echo "Building arm64 release binaries for $TRIPLE ..."
swift build -c release --triple "$TRIPLE" --product macos-control-center
swift build -c release --triple "$TRIPLE" --product macos-control-center-ui

BIN_DIR="$(swift build -c release --triple "$TRIPLE" --show-bin-path)"

mkdir -p "$DIST_DIR"
cp "$BIN_DIR/macos-control-center" "$DIST_DIR/macos-control-center"
chmod +x "$DIST_DIR/macos-control-center"

mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources"
cp "$BIN_DIR/macos-control-center-ui" "$APP_PATH/Contents/MacOS/macos-control-center-ui"
chmod +x "$APP_PATH/Contents/MacOS/macos-control-center-ui"

cat > "$APP_PATH/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>MacOSControlCenter</string>
  <key>CFBundleDisplayName</key>
  <string>macOS Control Center</string>
  <key>CFBundleIdentifier</key>
  <string>com.tructt.macos-control-center</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>CFBundleShortVersionString</key>
  <string>0.2.0</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleExecutable</key>
  <string>macos-control-center-ui</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>${MIN_MACOS}</string>
  <key>LSArchitecturePriority</key>
  <array>
    <string>arm64</string>
  </array>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST

if [[ -f "$ROOT_DIR/Assets/icon/AppIcon.icns" ]]; then
  cp "$ROOT_DIR/Assets/icon/AppIcon.icns" "$APP_PATH/Contents/Resources/AppIcon.icns"
fi

codesign --force --deep --sign - "$APP_PATH" >/dev/null 2>&1 || true
touch "$APP_PATH"

echo "Verifying architecture:"
lipo -archs "$DIST_DIR/macos-control-center"
lipo -archs "$APP_PATH/Contents/MacOS/macos-control-center-ui"
echo "Output:"
echo "  CLI: $DIST_DIR/macos-control-center"
echo "  APP: $APP_PATH"
