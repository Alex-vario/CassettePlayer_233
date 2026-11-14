#!/bin/bash

set -e

APP_NAME="CassettePlayer"
BUNDLE_ID="com.alexvario.CassettePlayer"
APP_VERSION="${APP_VERSION:-1.0}"
APP_BUILD="${APP_BUILD:-1}"

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/.build/release"
APP_DIR="$PROJECT_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "=== Сборка CassettePlayer ==="

swift build -c release

echo "=== Создание .app ==="

rm -rf "$APP_DIR"

mkdir -p \
    "$MACOS_DIR" \
    "$RESOURCES_DIR"

cp \
    "$BUILD_DIR/$APP_NAME" \
    "$MACOS_DIR/$APP_NAME"

if [ -d "$BUILD_DIR/CassettePlayer_CassettePlayer.bundle" ]; then
    cp -R \
        "$BUILD_DIR/CassettePlayer_CassettePlayer.bundle" \
        "$RESOURCES_DIR/"
fi

cp \
    "$PROJECT_DIR/AppIcon.icns" \
    "$RESOURCES_DIR/AppIcon.icns"

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
    "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>

    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>

    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>

    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>

    <key>CFBundleIconFile</key>
    <string>AppIcon.icns</string>

    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>

    <key>CFBundleName</key>
    <string>$APP_NAME</string>

    <key>CFBundlePackageType</key>
    <string>APPL</string>

    <key>CFBundleShortVersionString</key>
    <string>$APP_VERSION</string>

    <key>CFBundleVersion</key>
    <string>$APP_BUILD</string>

    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>

    <key>NSHighResolutionCapable</key>
    <true/>

    <key>NSLocalNetworkUsageDescription</key>
    <string>HM Remote позволяет управлять воспроизведением CassettePlayer с iPhone в локальной сети.</string>

    <key>NSBonjourServices</key>
    <array>
        <string>_hmremote._tcp</string>
    </array>

</dict>
</plist>
EOF

chmod +x "$MACOS_DIR/$APP_NAME"

# Remove Finder metadata copied with image resources; codesign rejects it.
xattr -cr "$APP_DIR"

# Sign the completed app bundle with its declared bundle identifier.
# The explicit designated requirement keeps TCC permissions associated
# with the app across local rebuilds, even without a Developer ID identity.
codesign \
    --force \
    --deep \
    --sign - \
    --identifier "$BUNDLE_ID" \
    --requirements "=designated => identifier \"$BUNDLE_ID\"" \
    "$APP_DIR"

# Verify the finished bundle after signing. Do not modify Info.plist afterwards.
codesign --verify --deep --strict --verbose=2 "$APP_DIR"

echo ""
echo "=== Готово ==="
echo "$APP_DIR"
echo ""
echo "Bundle ID:"
/usr/libexec/PlistBuddy \
    -c "Print :CFBundleIdentifier" \
    "$CONTENTS_DIR/Info.plist"

echo ""
echo "Проверка структуры:"
find "$APP_DIR/Contents" -maxdepth 2 -print

echo ""
echo "Для запуска:"
echo "open \"$APP_DIR\""
