#!/bin/bash
# 릴리스 빌드를 "dist/Input Latch.app" 번들로 묶는다.
# 번들로 실행해야 접근성 권한이 터미널이 아니라 앱 자체에 부여된다.
set -euo pipefail

cd "$(dirname "$0")/.."

APP="dist/Input Latch.app"
BUNDLE_ID="io.github.boysam111.input-latch"

# Apple Silicon과 Intel 맥 모두에서 실행되도록 두 아키텍처를 각각 빌드해 하나로 합친다.
MIN_OS="13.0"
swift build -c release --triple "arm64-apple-macosx$MIN_OS"
swift build -c release --triple "x86_64-apple-macosx$MIN_OS"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create \
    .build/arm64-apple-macosx/release/input-latch \
    .build/x86_64-apple-macosx/release/input-latch \
    -output "$APP/Contents/MacOS/InputLatch"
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
    <string>${MIN_OS}</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

# 애드혹 서명. 다시 빌드하면 서명이 바뀌어 접근성 권한을 다시 줘야 한다.
# Hardened Runtime을 켜서, 다른 프로세스가 라이브러리를 주입해 이 앱의 손쉬운 사용 권한을
# 빌려 쓰는 것을 막는다.
codesign --force --options runtime --sign - "$APP"

echo "완성: $APP"
