#!/bin/bash
# 앱 번들을 배포용 DMG로 묶는다. (Applications 폴더로 끌어다 놓는 형태)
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

echo "완성: $DMG"
