#!/bin/bash
# DMG 창 배경 이미지(assets/dmg-background.tiff)를 다시 만든다.
set -euo pipefail

cd "$(dirname "$0")/.."

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

swift scripts/make-dmg-background.swift "$WORK"
# 일반/레티나 화면용 이미지를 하나의 TIFF로 묶는다.
tiffutil -cathidpicheck "$WORK/background.png" "$WORK/background@2x.png" -out assets/dmg-background.tiff

echo "완성: assets/dmg-background.tiff"
