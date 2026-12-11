#!/bin/bash
# assets/icon-source.png 에서 assets/AppIcon.icns 를 다시 만든다.
set -euo pipefail

cd "$(dirname "$0")/.."

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

swift scripts/make-icon.swift assets/icon-source.png "$WORK/AppIcon.iconset"
iconutil -c icns "$WORK/AppIcon.iconset" -o assets/AppIcon.icns

echo "완성: assets/AppIcon.icns"
