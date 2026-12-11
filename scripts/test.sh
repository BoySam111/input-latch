#!/bin/bash
# 단위 테스트 실행.
# Xcode 없이 Command Line Tools만 있으면 SwiftPM이 Swift Testing 프레임워크를 찾지 못하므로
# 경로를 직접 넘겨준다. Xcode가 선택돼 있으면 그냥 swift test 를 쓴다.
set -euo pipefail

cd "$(dirname "$0")/.."

DEV_DIR="$(xcode-select -p)"
FRAMEWORKS="$DEV_DIR/Library/Developer/Frameworks"
LIBS="$DEV_DIR/Library/Developer/usr/lib"

if [[ "$DEV_DIR" == *CommandLineTools* && -d "$FRAMEWORKS/Testing.framework" ]]; then
    exec swift test \
        -Xswiftc -F"$FRAMEWORKS" \
        -Xlinker -F"$FRAMEWORKS" \
        -Xlinker -rpath -Xlinker "$FRAMEWORKS" \
        -Xlinker -rpath -Xlinker "$LIBS" \
        "$@"
fi

exec swift test "$@"
