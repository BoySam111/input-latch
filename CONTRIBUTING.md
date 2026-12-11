# 기여 안내

이슈와 PR 모두 환영합니다.

## 버그 제보

"이 앱에서 입력창을 인식하지 못한다", "입력 도중 한글이 풀린다" 같은 문제는 앱마다 원인이 다릅니다.
아래 로그가 있으면 바로 원인을 볼 수 있습니다.

```sh
swift build
.build/debug/input-latch --verbose
```

문제가 생기는 동작을 재현한 뒤 터미널에 찍힌 로그를 이슈에 붙여 주세요.
로그에는 앱 이름과 포커스된 요소의 종류만 나오고, 입력 내용이나 창 제목은 나오지 않습니다.

터미널에서 실행하면 손쉬운 사용 권한은 터미널 앱에 필요합니다. 메뉴바에서 설치된 Input Latch는 먼저 종료하세요.

## 개발

Swift 6 툴체인이 필요합니다. Xcode 없이 Command Line Tools만으로 빌드됩니다.

```sh
swift build          # 빌드
scripts/test.sh      # 단위 테스트
scripts/bundle.sh    # 앱 번들 생성
```

## PR

- 판단 로직(`Sources/InputLatchCore`)을 바꾸면 테스트를 함께 추가해 주세요.
- 특정 앱을 위한 예외를 넣을 때는 그 앱의 `--verbose` 로그를 PR 설명에 붙여 주세요.
- `scripts/test.sh`가 통과하는지 확인해 주세요.
