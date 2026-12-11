/// 같은 창 안의 탭 전환을 "창 제목이 바뀌었는가"로 추정할지 결정한다.
public enum TabDetection {
    /// 터미널은 명령이 실행되는 동안 창 제목이 수시로 바뀐다. 제목으로 탭 전환을 추정하면
    /// 한글 입력 도중에 영문으로 풀릴 수 있어서 제목 비교를 하지 않는다.
    /// (창 자체가 바뀌는 경우는 제목과 무관하게 감지된다.)
    public static let titleIgnoredBundleIDs: Set<String> = [
        "com.apple.Terminal",
        "com.googlecode.iterm2",
        "com.mitchellh.ghostty",
        "dev.warp.Warp-Stable",
        "net.kovidgoyal.kitty",
        "org.alacritty",
        "com.github.wez.wezterm",
        "co.zeit.hyper",
    ]

    public static func usesWindowTitle(bundleID: String?) -> Bool {
        guard let bundleID else { return true }
        return !titleIgnoredBundleIDs.contains(bundleID)
    }
}
