#!/bin/bash
# GitHub 릴리스에서 최신 Input Latch를 받아 /Applications 에 설치한다.
#
#   curl -fsSL https://raw.githubusercontent.com/BoySam111/input-latch/main/scripts/install.sh | bash
#
# 이 앱은 Apple 공증을 받지 않았다. 브라우저로 내려받으면 Gatekeeper가 실행을 막지만,
# curl로 받은 파일에는 격리 표시가 붙지 않아 바로 실행된다.
set -euo pipefail

REPO="BoySam111/input-latch"
APP_NAME="Input Latch.app"
BUNDLE_ID="io.github.boysam111.input-latch"
DEST="/Applications/$APP_NAME"
URL="https://github.com/$REPO/releases/latest/download/InputLatch.zip"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "내려받는 중: $URL"
curl -fsSL "$URL" -o "$WORK/InputLatch.zip"
ditto -x -k "$WORK/InputLatch.zip" "$WORK"

if [[ ! -d "$WORK/$APP_NAME" ]]; then
    echo "압축 파일 안에 '$APP_NAME' 이 없습니다." >&2
    exit 1
fi

# 실행 중인 이전 버전을 끄고 교체한다.
pkill -x InputLatch 2>/dev/null || true
rm -rf "$DEST"
ditto "$WORK/$APP_NAME" "$DEST"
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

# 서명이 빌드마다 달라서 이전 버전의 손쉬운 사용 권한은 새 버전에 적용되지 않는다.
# 남아 있는 항목을 지워야 설정 화면에서 다시 켤 수 있다.
tccutil reset Accessibility "$BUNDLE_ID" >/dev/null 2>&1 || true

open "$DEST"
echo "설치 완료: $DEST"
echo "안내 창을 따라 손쉬운 사용 권한을 켜 주세요."
