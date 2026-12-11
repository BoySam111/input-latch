public enum LatchAction: Equatable, Sendable {
    case none
    case switchToEnglish
}

/// 포커스 변화의 흐름을 보고 언제 영문으로 전환할지 결정한다.
///
/// 규칙:
/// - 텍스트 입력 → 비텍스트 로 "벗어나는 순간"에만 전환한다.
/// - 앱이 새로 활성화된 직후 포커스가 비텍스트면 전환한다.
/// - 비텍스트 → 비텍스트 이동에서는 다시 전환하지 않는다.
///   (감지가 안 되는 입력창에서 사용자가 직접 한글로 바꾼 것을 계속 되돌리지 않기 위함)
/// - unknown 은 상태를 바꾸지 않고 무시한다.
public struct LatchPolicy: Sendable {
    private var last: FocusKind?

    public init() {}

    /// 앞쪽 앱이 바뀌었을 때 호출. 다음 관측을 "새로 진입"으로 취급한다.
    public mutating func appActivated() {
        last = nil
    }

    public mutating func observe(_ kind: FocusKind) -> LatchAction {
        switch kind {
        case .unknown:
            return .none
        case .text:
            last = .text
            return .none
        case .nonText:
            let wasAlreadyOutside = (last == .nonText)
            last = .nonText
            return wasAlreadyOutside ? .none : .switchToEnglish
        }
    }
}
