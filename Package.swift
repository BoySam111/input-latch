// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "input-latch",
    platforms: [.macOS(.v13)],
    targets: [
        // 순수 판단 로직 (AX/TIS 의존 없음, 테스트 대상)
        .target(name: "InputLatchCore"),
        // 메뉴바 앱: 접근성 API로 포커스를 감시하고 입력 소스를 전환
        .executableTarget(name: "input-latch", dependencies: ["InputLatchCore"]),
        .testTarget(name: "InputLatchCoreTests", dependencies: ["InputLatchCore"]),
    ]
)
