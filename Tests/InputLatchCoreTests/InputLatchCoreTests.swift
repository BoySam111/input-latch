import Testing
@testable import InputLatchCore

@Suite struct FocusClassifierTests {
    @Test(arguments: ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"])
    func 표준_텍스트_role은_텍스트로_분류(role: String) {
        #expect(FocusClassifier.classify(FocusSnapshot(role: role)) == .text)
    }

    @Test(arguments: ["AXList", "AXOutline", "AXButton", "AXWebArea", "AXScrollArea", "AXWindow"])
    func 일반_role은_비텍스트로_분류(role: String) {
        #expect(FocusClassifier.classify(FocusSnapshot(role: role)) == .nonText)
    }

    @Test func 커스텀_에디터는_편집가능과_캐럿으로_텍스트_판정() {
        let editor = FocusSnapshot(role: "AXGroup", isValueSettable: true, hasSelectedTextRange: true)
        #expect(FocusClassifier.classify(editor) == .text)
    }

    @Test func 선택만_가능한_읽기전용_영역은_비텍스트() {
        let readOnly = FocusSnapshot(role: "AXWebArea", isValueSettable: false, hasSelectedTextRange: true)
        #expect(FocusClassifier.classify(readOnly) == .nonText)
    }

    @Test(arguments: ["AXMenu", "AXMenuItem", "AXMenuBar", "AXMenuBarItem"])
    func 메뉴는_판정에서_제외(role: String) {
        #expect(FocusClassifier.classify(FocusSnapshot(role: role)) == .unknown)
    }

    @Test func 입력창에서_메뉴를_열었다_닫아도_전환_없음() {
        var policy = LatchPolicy()
        #expect(policy.observe(.text) == .none)
        #expect(policy.observe(FocusClassifier.classify(FocusSnapshot(role: "AXMenu"))) == .none)
        #expect(policy.observe(.text) == .none)
    }

    @Test func role이_없으면_비텍스트() {
        #expect(FocusClassifier.classify(FocusSnapshot(role: nil)) == .nonText)
    }
}

@Suite struct TabDetectionTests {
    @Test(arguments: ["com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty"])
    func 터미널은_창_제목으로_탭을_추정하지_않음(bundleID: String) {
        #expect(!TabDetection.usesWindowTitle(bundleID: bundleID))
    }

    @Test(arguments: ["com.google.Chrome", "com.apple.Safari", "com.microsoft.VSCode"])
    func 그_외_앱은_창_제목을_사용(bundleID: String) {
        #expect(TabDetection.usesWindowTitle(bundleID: bundleID))
    }

    @Test func 번들_ID를_모르면_창_제목을_사용() {
        #expect(TabDetection.usesWindowTitle(bundleID: nil))
    }
}

@Suite struct LatchPolicyTests {
    @Test func 텍스트에서_벗어나면_영문으로_전환() {
        var policy = LatchPolicy()
        #expect(policy.observe(.text) == .none)
        #expect(policy.observe(.nonText) == .switchToEnglish)
    }

    @Test func 텍스트_사이_이동은_전환_없음() {
        var policy = LatchPolicy()
        #expect(policy.observe(.text) == .none)
        #expect(policy.observe(.text) == .none)
    }

    @Test func 비텍스트_사이_이동은_다시_전환하지_않음() {
        var policy = LatchPolicy()
        #expect(policy.observe(.nonText) == .switchToEnglish)
        #expect(policy.observe(.nonText) == .none)
        #expect(policy.observe(.nonText) == .none)
    }

    @Test(arguments: [FocusKind.text, .nonText, .unknown])
    func 창이_바뀌면_포커스_종류와_무관하게_전환(kind: FocusKind) {
        var policy = LatchPolicy()
        #expect(policy.observe(.text) == .none)
        #expect(policy.observe(kind, windowChanged: true) == .switchToEnglish)
    }

    @Test func 창_변경_후_같은_창의_입력창에서는_유지() {
        var policy = LatchPolicy()
        #expect(policy.observe(.text, windowChanged: true) == .switchToEnglish)
        #expect(policy.observe(.text) == .none)
        #expect(policy.observe(.nonText) == .switchToEnglish)
    }

    @Test func 창_변경_후_같은_창의_비텍스트_이동은_전환_없음() {
        var policy = LatchPolicy()
        #expect(policy.observe(.nonText, windowChanged: true) == .switchToEnglish)
        #expect(policy.observe(.nonText) == .none)
    }

    @Test func unknown은_상태를_바꾸지_않음() {
        var policy = LatchPolicy()
        #expect(policy.observe(.text) == .none)
        #expect(policy.observe(.unknown) == .none)
        #expect(policy.observe(.nonText) == .switchToEnglish)

        #expect(policy.observe(.unknown) == .none)
        #expect(policy.observe(.nonText) == .none)
    }
}
