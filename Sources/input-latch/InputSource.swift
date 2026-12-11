import Carbon.HIToolbox

/// Text Input Source Services 래퍼. 메인 스레드에서만 호출한다.
@MainActor
enum InputSource {
    enum SwitchResult: Equatable {
        case alreadyEnglish(String)
        case switched(String)
        case failed
    }

    /// 현재 선택된 키보드 입력 소스의 ID (예: com.apple.inputmethod.Korean.2SetKorean).
    static func currentID() -> String? {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return id(of: source)
    }

    /// 전환 대상이 되는 영문 자판. 사용자가 가장 최근에 쓴 ASCII 자판(ABC, US, Dvorak 등)을 따른다.
    static func englishLayout() -> TISInputSource? {
        TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue()
    }

    static func englishLayoutID() -> String? {
        englishLayout().flatMap(id(of:))
    }

    static func switchToEnglish() -> SwitchResult {
        guard let target = englishLayout(), let targetID = id(of: target) else { return .failed }
        if currentID() == targetID { return .alreadyEnglish(targetID) }
        return TISSelectInputSource(target) == noErr ? .switched(targetID) : .failed
    }

    private static func id(of source: TISInputSource) -> String? {
        guard let pointer = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return nil }
        return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
    }
}
