<div align="center">

<img src="assets/icon.png" width="128" alt="Input Latch 아이콘" />

# Input Latch

**입력창을 벗어나면 입력 소스를 자동으로 영문으로 되돌려주는 macOS 메뉴바 앱**

A macOS menu bar app that switches the input source back to English whenever focus leaves a text field.

[![Release](https://img.shields.io/github/v/release/BoySam111/input-latch)](https://github.com/BoySam111/input-latch/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey.svg)

</div>

## 왜 필요한가

한글 입력 상태에서는 Finder 등에서 일부 단축키(단일 키, 문자 기반 단축키)가 먹히지 않는다.
매번 한/영 전환을 직접 하는 대신, 입력이 끝나면 자동으로 영문으로 "래치"되도록 한다.

## 동작

- 입력창 안에서는 사용자가 고른 입력 소스를 그대로 둔다.
- 입력창을 벗어나면 영문으로 바꾼다.
- 앱, 창, 탭을 바꾸면 영문으로 바꾼다. 새로 포커스된 곳이 입력창이어도 마찬가지다.

영문 자판은 가장 최근에 쓴 것(ABC, US, Dvorak 등)을 따른다.

## 요구 사항

- macOS 13 (Ventura) 이상
- Apple Silicon 또는 Intel 맥

## 설치

터미널에 아래 한 줄을 붙여넣으면 최신 버전이 `/Applications`에 설치되고 바로 실행된다.

```sh
curl -fsSL https://raw.githubusercontent.com/BoySam111/input-latch/main/scripts/install.sh \
  | bash
```

처음 실행하면 **손쉬운 사용(Accessibility) 권한** 안내 창이 뜬다.

1. "시스템 설정 열기"를 누른다.
2. 목록에서 Input Latch 스위치를 켠다.
3. 안내 창이 "완료"로 바뀌면 그때부터 동작한다.

### DMG로 직접 설치

[Releases](https://github.com/BoySam111/input-latch/releases/latest)에서 DMG를 받아 Applications 폴더로 끌어다 놓아도 된다.
다만 이 앱은 Apple 공증을 받지 않아서 처음 실행할 때 macOS가 막는다.
시스템 설정 → 개인정보 보호 및 보안 → 맨 아래 "그래도 열기"를 눌러야 한다.

### 업데이트

설치 명령을 다시 실행한다. 서명이 버전마다 달라서 손쉬운 사용 권한은 업데이트 후 다시 켜야 한다.

### 삭제

```sh
pkill -x InputLatch
rm -rf "/Applications/Input Latch.app"
tccutil reset Accessibility io.github.boysam111.input-latch
```

## 사용

메뉴바의 키보드 아이콘에서 설정한다.

- **자동 영문 전환** — 동작을 켜고 끈다.
- **로그인 시 자동 실행** — 맥을 켤 때 함께 시작한다.

## 개인정보와 권한

손쉬운 사용 권한으로 하는 일은 아래가 전부다.

- 맨 앞 앱에서 포커스된 요소의 종류(입력창인지 아닌지)를 읽는다.
- 탭 전환을 알아내기 위해 포커스된 창의 제목을 직전 값과 비교한다. 제목은 메모리에서 비교에만 쓰고 저장하거나 기록하지 않는다.
- Electron 앱이 입력창 정보를 노출하도록 해당 앱의 접근성 옵션을 켠다.
- 입력 소스를 영문으로 바꾼다.

입력한 글자는 읽지 않는다. 네트워크 통신을 하지 않으며, 저장하는 것은 켜짐/꺼짐 설정 하나뿐이다.

## 알려진 한계

- Spotlight, Raycast, Alfred 같은 패널은 감지하지 못한다. 거기서 한글로 바꾸고 닫으면 한글이 남는다.
- 입력창을 표준 방식으로 노출하지 않는 앱(캔버스 기반 편집기 등)에서는 입력창을 인식하지 못할 수 있다.
  이 경우 들어갈 때 영문으로 바뀌고, 직접 한글로 바꾸면 그 창이나 탭을 떠날 때까지 유지된다.
- 탭 전환은 창 제목이 바뀌었는지로 판단한다. 제목이 같은 탭끼리 오가면 감지하지 못한다.
- 터미널 앱에서는 명령 실행 중 제목이 수시로 바뀌므로 탭 전환을 제목으로 판단하지 않는다.

## 개발

Swift 6 툴체인이 필요하다. Xcode 없이 Command Line Tools만으로 빌드된다.

```sh
swift build                              # 디버그 빌드
.build/debug/input-latch --status        # 권한/입력 소스 상태 확인
.build/debug/input-latch --verbose       # 메뉴바 앱 실행 + 포커스 판정 로그
scripts/test.sh                          # 단위 테스트
scripts/bundle.sh                        # "dist/Input Latch.app" 번들 생성 (유니버설)
scripts/dmg.sh                           # 배포용 DMG와 zip 생성
scripts/make-icon.sh                     # assets/icon-source.png → 아이콘 파일
scripts/make-dmg-background.sh           # DMG 창의 설치 안내 배경 생성
```

터미널에서 바이너리를 직접 실행하면 손쉬운 사용 권한은 터미널 앱에 붙는다.
다시 빌드해도 권한이 유지되므로 개발 중에는 이 방식이 편하다.
번들은 애드혹 서명이라 다시 빌드할 때마다 권한 항목을 지우고 새로 켜야 한다.

### 구조

- `Sources/InputLatchCore` — 순수 판단 로직. 포커스 요소 분류(`FocusClassifier`), 전환 시점 결정(`LatchPolicy`), 탭 감지 대상(`TabDetection`).
- `Sources/input-latch` — 메뉴바 앱. 접근성 API로 맨 앞 앱의 포커스를 감시(`FocusWatcher`)하고 입력 소스를 전환(`InputSource`).

### 전환 규칙

- 앱, 창, 탭이 바뀌면 새 포커스가 입력창이어도 영문으로 전환한다.
- 같은 창 안에서는 입력창에서 벗어나는 순간에 영문으로 전환한다.
- 같은 창 안에서 입력창이 아닌 요소 사이를 이동할 때는 다시 전환하지 않는다 (직접 한글로 바꾼 것을 계속 되돌리지 않기 위함).
- 메뉴로 포커스가 옮겨가는 것, 앱이 접근성 질의에 응답하지 않는 것은 판정에서 제외한다.

## 기여

이슈와 PR을 환영한다. 동작이 이상한 앱을 제보할 때는 [CONTRIBUTING.md](CONTRIBUTING.md)의 방법으로 얻은 `--verbose` 로그를 함께 붙여주면 된다.
보안 문제는 [SECURITY.md](SECURITY.md)를 따른다.

## 라이선스

[MIT](LICENSE)
