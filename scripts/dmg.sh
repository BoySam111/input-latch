#!/bin/bash
# 앱 번들을 배포용 파일로 묶는다.
# - DMG: 직접 내려받아 Applications 폴더로 끌어다 놓는 형태 (창에 설치 안내 배경이 깔린다)
# - InputLatch.zip: scripts/install.sh 가 내려받는 파일 (릴리스마다 같은 이름)
#
# DMG 창 배치는 Finder를 스크립트로 조작해서 만든다. 처음 실행하면 macOS가
# "터미널이 Finder를 제어하도록 허용" 여부를 물을 수 있다.
set -euo pipefail

cd "$(dirname "$0")/.."

scripts/bundle.sh

APP="dist/Input Latch.app"
VOLUME="Input Latch"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
DMG="dist/InputLatch-$VERSION.dmg"

if [[ -e "/Volumes/$VOLUME" ]]; then
    echo "'/Volumes/$VOLUME' 이 이미 마운트되어 있습니다. 추출한 뒤 다시 실행하세요." >&2
    exit 1
fi

WORK="$(mktemp -d)"
MOUNTED=""
cleanup() {
    [[ -n "$MOUNTED" ]] && hdiutil detach "$MOUNTED" -quiet -force 2>/dev/null || true
    rm -rf "$WORK"
}
trap cleanup EXIT

STAGING="$WORK/staging"
mkdir -p "$STAGING/.background"
cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
cp assets/dmg-background.tiff "$STAGING/.background/background.tiff"

# 창 배치를 기록하려면 먼저 쓰기 가능한 이미지로 만들어 마운트해야 한다.
hdiutil create -volname "$VOLUME" -srcfolder "$STAGING" -fs HFS+ -format UDRW -ov "$WORK/rw.dmg" >/dev/null
hdiutil attach "$WORK/rw.dmg" -readwrite -noverify -noautoopen >/dev/null
MOUNTED="/Volumes/$VOLUME"

# 창 크기와 아이콘 위치는 scripts/make-dmg-background.swift 의 값과 맞춰야 한다.
if ! osascript <<APPLESCRIPT
tell application "Finder"
    tell disk "$VOLUME"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set bounds of container window to {200, 120, 840, 548}
        set viewOptions to icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 112
        set text size of viewOptions to 13
        set background picture of viewOptions to file ".background:background.tiff"
        set position of item "Input Latch.app" to {170, 215}
        set position of item "Applications" to {470, 215}
        update without registering applications
        delay 1
        close
    end tell
end tell
APPLESCRIPT
then
    echo "경고: Finder로 창 배치를 설정하지 못했습니다. 안내 배경 없이 DMG를 만듭니다." >&2
fi

# 마운트 중에 macOS가 만든 색인 폴더는 배포본에 넣지 않는다.
rm -rf "$MOUNTED/.fseventsd"
sync
hdiutil detach "$MOUNTED" -quiet
MOUNTED=""

rm -f "$DMG"
hdiutil convert "$WORK/rw.dmg" -format UDZO -o "$DMG" >/dev/null

ZIP="dist/InputLatch.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "완성: $DMG"
echo "완성: $ZIP"
