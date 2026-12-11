import AppKit
import ApplicationServices

/// 첫 실행 시 손쉬운 사용 권한을 안내하는 창.
///
/// macOS는 앱이 이 권한을 스스로 켜는 것을 허용하지 않는다. 할 수 있는 최선은
/// 앱을 권한 목록에 등록하고, 설정 화면을 바로 열어주고, 켜지는 순간을 감지하는 것이다.
@MainActor
final class OnboardingWindowController: NSWindowController {
    private let statusLabel = NSTextField(labelWithString: "")
    private let primaryButton = NSButton(title: "", target: nil, action: nil)
    private let laterButton = NSButton(title: "나중에", target: nil, action: nil)
    private var trusted = false

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 440, height: 320),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Input Latch 설정"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        buildContent()
        update(trusted: false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func present() {
        // 메뉴바 전용 앱이라 직접 앞으로 가져와야 창이 보인다.
        NSApp.activate(ignoringOtherApps: true)
        window?.center()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }

    func update(trusted: Bool) {
        self.trusted = trusted
        if trusted {
            statusLabel.stringValue = "✓ 권한이 허용되었습니다. 이제 자동으로 동작합니다."
            statusLabel.textColor = .systemGreen
            primaryButton.title = "완료"
            laterButton.isHidden = true
        } else {
            statusLabel.stringValue = "권한을 기다리는 중…"
            statusLabel.textColor = .secondaryLabelColor
            primaryButton.title = "시스템 설정 열기"
            laterButton.isHidden = false
        }
    }

    // MARK: - 구성

    private func buildContent() {
        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 40, weight: .regular)
        icon.contentTintColor = .controlAccentColor

        let title = NSTextField(labelWithString: "손쉬운 사용 권한이 필요합니다")
        title.font = .systemFont(ofSize: 17, weight: .semibold)

        let body = NSTextField(wrappingLabelWithString: """
            Input Latch는 지금 포커스가 입력창에 있는지 확인하려고 이 권한을 사용합니다. \
            입력한 글자는 읽거나 저장하지 않습니다.
            """)
        body.textColor = .secondaryLabelColor

        // 번들 없이 터미널에서 직접 실행하면 권한 목록에는 터미널 앱 이름으로 나타난다.
        let listName = Bundle.main.bundleIdentifier == nil
            ? "이 앱을 실행한 터미널 앱(예: Terminal)"
            : "Input Latch"
        let steps = NSTextField(wrappingLabelWithString: """
            1. 아래 버튼을 눌러 시스템 설정을 엽니다.
            2. 목록에서 \(listName) 스위치를 켭니다.
            3. 이 창이 자동으로 완료 상태로 바뀝니다.
            """)

        statusLabel.font = .systemFont(ofSize: 12)

        primaryButton.target = self
        primaryButton.action = #selector(primaryAction)
        primaryButton.keyEquivalent = "\r"
        primaryButton.bezelStyle = .rounded

        laterButton.target = self
        laterButton.action = #selector(closeWindow)
        laterButton.bezelStyle = .rounded

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let buttons = NSStackView(views: [statusLabel, spacer, laterButton, primaryButton])
        buttons.orientation = .horizontal
        buttons.spacing = 8

        let stack = NSStackView(views: [icon, title, body, steps, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.setCustomSpacing(20, after: steps)
        stack.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 20, right: 24)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            content.widthAnchor.constraint(equalToConstant: 440),
            buttons.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -48),
            // 줄바꿈 라벨은 폭을 고정해야 창 밖으로 넘치지 않고 줄이 바뀐다.
            body.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -48),
            steps.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -48),
        ])
        window?.contentView = content
    }

    // MARK: - 동작

    @objc private func primaryAction() {
        if trusted {
            closeWindow()
            return
        }
        // 프롬프트 옵션으로 호출하면 앱이 권한 목록에 등록되어, 사용자는 스위치만 켜면 된다.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        // 시스템 알림이 뜨지 않는 경우에도 설정 화면에 도달하도록 직접 연다.
        Self.openAccessibilitySettings()
    }

    @objc private func closeWindow() {
        window?.close()
    }

    static func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
