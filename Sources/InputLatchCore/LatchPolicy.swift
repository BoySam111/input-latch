public enum LatchAction: Equatable, Sendable {
    case none
    case switchToEnglish
}

/// 포커스 변화의 흐름을 보고 언제 영문으로 전환할지 결정한다.
///
/// 규칙:
/// - 포커스된 창이 바뀌면(앱·창·탭 전환) 새 포커스가 입력창이어도 항상 전환한다.
/// - 같은 창 안에서는 텍스트 입력 → 비텍스트 로 "벗어나는 순간"에만 전환한다.
/// - 같은 창 안의 비텍스트 → 비텍스트 이동에서는 다시 전환하지 않는다.
///   (감지가 안 되는 입력창에서 사용자가 직접 한글로 바꾼 것을 계속 되돌리지 않기 위함)
/// - 같은 창 안의 unknown 은 상태를 바꾸지 않고 무시한다.
public struct LatchPolicy: Sendable {
    private var last: FocusKind?

    public init() {}

    public mutating func observe(_ kind: FocusKind, windowChanged: Bool = false) -> LatchAction {
        if windowChanged {
            last = (kind == .unknown) ? nil : kind
            return .switchToEnglish
        }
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
