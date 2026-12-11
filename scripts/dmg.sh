#!/bin/bash
# 앱 번들을 배포용 파일로 묶는다.
# - DMG: 직접 내려받아 Applications 폴더로 끌어다 놓는 형태
# - InputLatch.zip: scripts/install.sh 가 내려받는 파일 (릴리스마다 같은 이름)
set -euo pipefail

cd "$(dirname "$0")/.."

scripts/bundle.sh

APP="dist/Input Latch.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
DMG="dist/InputLatch-$VERSION.dmg"

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

hdiutil create -volname "Input Latch" -srcfolder "$STAGING" -ov -format UDZO "$DMG" >/dev/null

ZIP="dist/InputLatch.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "완성: $DMG"
echo "완성: $ZIP"
