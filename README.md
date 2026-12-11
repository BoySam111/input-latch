# input-latch

macOS에서 텍스트 입력창을 벗어나면 입력 소스를 자동으로 영문으로 되돌려주는 유틸리티.

## 왜 필요한가

한글 입력 상태에서는 Finder 등에서 일부 단축키(단일 키, 문자 기반 단축키)가 먹히지 않는다.
매번 한/영 전환을 직접 하는 대신, 텍스트 입력이 끝나면 자동으로 영문으로 "래치"되도록 한다.

## 동작 아이디어

- 포커스가 텍스트 입력 요소(input box)에 있을 때: 사용자가 고른 입력 소스를 그대로 유지
- 포커스가 입력 요소를 벗어날 때: 즉시 영문 입력 소스로 전환

## 설치

터미널에 아래 한 줄을 붙여넣으면 최신 버전이 `/Applications`에 설치되고 바로 실행된다.

```sh
curl -fsSL https://raw.githubusercontent.com/BoySam111/input-latch/main/scripts/install.sh | bash
```

이 앱은 Apple 공증을 받지 않았다. 릴리스의 DMG를 브라우저로 직접 받으면 처음 실행할 때 macOS가 막는다.
그 경우 시스템 설정 → 개인정보 보호 및 보안 → 맨 아래 "그래도 열기"를 눌러야 한다.

업데이트할 때도 같은 명령을 다시 실행한다. 서명이 버전마다 달라서 손쉬운 사용 권한은 업데이트 후 다시 켜야 한다.

## 빌드와 실행

Swift 6 툴체인이 필요하다 (Xcode 없이 Command Line Tools만으로 빌드된다).

```sh
swift build                              # 디버그 빌드
.build/debug/input-latch --status        # 권한/입력 소스 상태 확인
.build/debug/input-latch --verbose       # 메뉴바 앱 실행 + 포커스 판정 로그
scripts/test.sh                          # 단위 테스트
scripts/bundle.sh                        # "dist/Input Latch.app" 번들 생성
scripts/dmg.sh                           # 배포용 DMG와 zip 생성
scripts/make-icon.sh                     # assets/icon-source.png → assets/AppIcon.icns
```

## 손쉬운 사용 권한

포커스 요소를 읽으려면 **손쉬운 사용(Accessibility) 권한**이 필요하다.
macOS는 이 권한을 앱이나 설치 스크립트가 대신 켜는 것을 허용하지 않는다 (사용자가 직접 스위치를 켜야 한다).
그래서 첫 실행 때 안내 창을 띄워 과정을 최대한 줄인다.

1. 안내 창의 "시스템 설정 열기"를 누르면 앱이 권한 목록에 등록되고 해당 설정 화면이 바로 열린다.
2. 사용자가 Input Latch 스위치를 켠다.
3. 앱이 이를 감지해 재시작 없이 바로 동작을 시작한다.

터미널에서 바이너리를 직접 실행하면 권한은 터미널 앱에, 번들(`Input Latch.app`)로 실행하면 앱 자체에 부여된다.
권한이 없는 동안에는 아무 동작도 하지 않는다.

개발 중에는 터미널에서 디버그 바이너리를 실행하는 편이 편하다. 권한이 터미널 앱에 붙어서 다시 빌드해도 유지된다.

## 구조

- `Sources/InputLatchCore` — 순수 판단 로직. 포커스 요소 분류(`FocusClassifier`)와 전환 시점 결정(`LatchPolicy`).
- `Sources/input-latch` — 메뉴바 앱. 접근성 API로 맨 앞 앱의 포커스를 감시(`FocusWatcher`)하고 입력 소스를 전환(`InputSource`).

전환 규칙:

- 앱, 창, 탭이 바뀌면 새 포커스가 입력창이어도 영문으로 전환한다. 탭 전환은 포커스 이벤트 시점에 창 제목이 달라졌는지로 판단한다.
- 같은 창 안에서는 텍스트 입력 → 비텍스트로 벗어나는 순간에 영문으로 전환한다.
- 같은 창 안에서 비텍스트 요소 사이를 이동할 때는 다시 전환하지 않는다 (직접 한글로 바꾼 것을 계속 되돌리지 않기 위함).

## 알려진 한계

- Spotlight, Raycast 같은 비활성 패널은 맨 앞 앱이 바뀌지 않아서 감지하지 못한다.
- 접근성 트리에 입력창을 표준 role로 노출하지 않는 앱에서는 입력창을 인식하지 못할 수 있다.

## 상태

MVP 구현 단계 — 빌드와 단위 테스트는 통과, 실제 앱별 동작 검증은 아직.
