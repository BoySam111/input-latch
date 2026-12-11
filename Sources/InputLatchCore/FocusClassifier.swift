/// 포커스된 요소가 텍스트 입력인지에 대한 판단 결과.
public enum FocusKind: Equatable, Sendable {
    /// 텍스트 입력 요소 — 사용자가 고른 입력 소스를 유지한다.
    case text
    /// 텍스트 입력이 아닌 요소(또는 포커스 없음) — 영문으로 래치 대상.
    case nonText
    /// 앱이 접근성 질의에 응답하지 않음 — 아무것도 하지 않는다.
    case unknown
}

/// 접근성 API에서 읽어온 포커스 요소의 속성 스냅샷.
public struct FocusSnapshot: Equatable, Sendable {
    public var role: String?
    public var subrole: String?
    /// AXValue 속성을 쓸 수 있는가 (편집 가능한 요소의 신호).
    public var isValueSettable: Bool
    /// AXSelectedTextRange 속성이 있는가 (캐럿/선택 영역이 있는 요소의 신호).
    public var hasSelectedTextRange: Bool

    public init(
        role: String?,
        subrole: String? = nil,
        isValueSettable: Bool = false,
        hasSelectedTextRange: Bool = false
    ) {
        self.role = role
        self.subrole = subrole
        self.isValueSettable = isValueSettable
        self.hasSelectedTextRange = hasSelectedTextRange
    }
}

public enum FocusClassifier {
    /// 역할만으로 텍스트 입력이라고 볼 수 있는 AX role.
    public static let textRoles: Set<String> = [
        "AXTextField",
        "AXTextArea",
        "AXComboBox",
        "AXSearchField",
    ]

    /// 잠깐 떴다 사라지는 요소의 role. 입력창에서 우클릭 메뉴를 열었다고 한글이 풀리면 안 되므로
    /// 포커스가 여기로 옮겨간 것은 판정에서 제외한다.
    public static let transientRoles: Set<String> = [
        "AXMenu",
        "AXMenuItem",
        "AXMenuBar",
        "AXMenuBarItem",
    ]

    public static func classify(_ snapshot: FocusSnapshot) -> FocusKind {
        if let role = snapshot.role, transientRoles.contains(role) {
            return .unknown
        }
        if let role = snapshot.role, textRoles.contains(role) {
            return .text
        }
        // 표준 role을 쓰지 않는 커스텀 에디터: 값 편집 가능 + 캐럿이 있으면 텍스트 입력으로 본다.
        if snapshot.isValueSettable && snapshot.hasSelectedTextRange {
            return .text
        }
        return .nonText
    }
}
