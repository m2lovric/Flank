#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Flank"
BUNDLE_ID="${FLANK_BUNDLE_ID:-io.github.flank.app}"
VERSION="${FLANK_VERSION:-1.0.0}"
BUILD_NUMBER="${FLANK_BUILD_NUMBER:-1}"
CONFIGURATION="${FLANK_CONFIG:-release}"

BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/${APP_NAME}.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
BINARY_PATH="$ROOT_DIR/.build/${CONFIGURATION}/${APP_NAME}"

echo "▶ Building ${APP_NAME} (${CONFIGURATION})..."
cd "$ROOT_DIR"
# shellcheck disable=SC2086
swift build -c "$CONFIGURATION" ${FLANK_SWIFT_BUILD_FLAGS:-}

if [[ ! -f "$BINARY_PATH" ]]; then
    echo "error: binary not found at $BINARY_PATH" >&2
    exit 1
fi

echo "▶ Assembling ${APP_NAME}.app..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BINARY_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Flank Contributors. MIT License.</string>
</dict>
</plist>
EOF

echo "▶ Generating AppIcon.icns..."
"$BINARY_PATH" --render-app-icns "$RESOURCES_DIR/AppIcon.icns"

echo "▶ Ad-hoc code signing..."
codesign --force --deep --sign - "$APP_BUNDLE"
plutil -lint "$CONTENTS_DIR/Info.plist"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "✓ Built $APP_BUNDLE"
