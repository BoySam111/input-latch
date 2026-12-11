# input-latch

macOS에서 텍스트 입력창을 벗어나면 입력 소스를 자동으로 영문으로 되돌려주는 유틸리티.

## 왜 필요한가

한글 입력 상태에서는 Finder 등에서 일부 단축키(단일 키, 문자 기반 단축키)가 먹히지 않는다.
매번 한/영 전환을 직접 하는 대신, 텍스트 입력이 끝나면 자동으로 영문으로 "래치"되도록 한다.

## 동작 아이디어

- 포커스가 텍스트 입력 요소(input box)에 있을 때: 사용자가 고른 입력 소스를 그대로 유지
- 포커스가 입력 요소를 벗어날 때: 즉시 영문 입력 소스로 전환

## 빌드와 실행

Swift 6 툴체인이 필요하다 (Xcode 없이 Command Line Tools만으로 빌드된다).

```sh
swift build                              # 디버그 빌드
.build/debug/input-latch --status        # 권한/입력 소스 상태 확인
.build/debug/input-latch --verbose       # 메뉴바 앱 실행 + 포커스 판정 로그
scripts/test.sh                          # 단위 테스트
scripts/bundle.sh                        # dist/InputLatch.app 번들 생성
```

처음 실행하면 **손쉬운 사용(Accessibility) 권한**을 요청한다.
터미널에서 바이너리를 직접 실행하면 권한은 터미널 앱에, 번들(`InputLatch.app`)로 실행하면 앱 자체에 부여된다.
권한이 없는 동안에는 아무 동작도 하지 않는다.

## 구조

- `Sources/InputLatchCore` — 순수 판단 로직. 포커스 요소 분류(`FocusClassifier`)와 전환 시점 결정(`LatchPolicy`).
- `Sources/input-latch` — 메뉴바 앱. 접근성 API로 맨 앞 앱의 포커스를 감시(`FocusWatcher`)하고 입력 소스를 전환(`InputSource`).

전환 규칙:

- 텍스트 입력 → 비텍스트로 벗어나는 순간, 그리고 앱 전환 직후 포커스가 비텍스트일 때 영문으로 전환한다.
- 비텍스트 요소 사이를 이동할 때는 다시 전환하지 않는다 (직접 한글로 바꾼 것을 계속 되돌리지 않기 위함).
- 앱이 접근성 질의에 응답하지 않으면 아무것도 하지 않는다.

## 알려진 한계

- Spotlight, Raycast 같은 비활성 패널은 맨 앞 앱이 바뀌지 않아서 감지하지 못한다.
- 접근성 트리에 입력창을 표준 role로 노출하지 않는 앱에서는 입력창을 인식하지 못할 수 있다.

## 상태

MVP 구현 단계 — 빌드와 단위 테스트는 통과, 실제 앱별 동작 검증은 아직.
