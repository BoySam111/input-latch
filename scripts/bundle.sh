#!/bin/bash
# 릴리스 빌드를 "dist/Input Latch.app" 번들로 묶는다.
# 번들로 실행해야 접근성 권한이 터미널이 아니라 앱 자체에 부여된다.
set -euo pipefail

cd "$(dirname "$0")/.."

APP="dist/Input Latch.app"
BUNDLE_ID="local.input-latch.InputLatch"

swift build -c release

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/input-latch "$APP/Contents/MacOS/InputLatch"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>InputLatch</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleName</key>
    <string>Input Latch</string>
    <key>CFBundleDisplayName</key>
    <string>Input Latch</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

# 애드혹 서명. 다시 빌드하면 서명이 바뀌어 접근성 권한을 다시 줘야 할 수 있다.
codesign --force --sign - "$APP"

echo "완성: $APP"
