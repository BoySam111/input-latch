import AppKit
import ApplicationServices

let arguments = Set(CommandLine.arguments.dropFirst())

if arguments.contains("--help") || arguments.contains("-h") {
    print("""
    input-latch — 텍스트 입력창을 벗어나면 입력 소스를 영문으로 되돌린다.

    사용법: input-latch [옵션]
      --verbose   포커스 판정 로그를 stderr로 출력
      --status    권한/입력 소스 상태만 출력하고 종료
    """)
    exit(0)
}

if arguments.contains("--status") {
    print("접근성 권한: \(AXIsProcessTrusted() ? "허용됨" : "없음")")
    print("현재 입력 소스: \(InputSource.currentID() ?? "알 수 없음")")
    print("영문 전환 대상: \(InputSource.englishLayoutID() ?? "찾지 못함")")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate(verbose: arguments.contains("--verbose"))
app.delegate = delegate
// Dock 아이콘 없이 메뉴바에만 표시한다.
app.setActivationPolicy(.accessory)
app.run()
