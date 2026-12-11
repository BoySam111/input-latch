import AppKit
import ApplicationServices
import InputLatchCore
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let disabledKey = "disabled"

    private let verbose: Bool
    private let watcher = FocusWatcher()
    private var policy = LatchPolicy()
    private var statusItem: NSStatusItem?
    private var trustTimer: Timer?
    private var trusted = false
    private var onboarding: OnboardingWindowController?

    private var enabled: Bool {
        get { !UserDefaults.standard.bool(forKey: Self.disabledKey) }
        set { UserDefaults.standard.set(!newValue, forKey: Self.disabledKey) }
    }

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        trusted = AXIsProcessTrusted()
        refreshMenu()
        // 권한이 없으면 안내 창으로 설정 과정을 이끈다.
        if !trusted { showOnboarding() }

        watcher.onFocus = { [weak self] reading, windowChanged in
            self?.handle(reading, windowChanged: windowChanged)
        }
        watcher.start()

        // 권한은 실행 중에 부여/회수될 수 있으므로 주기적으로 확인한다.
        trustTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkTrust() }
        }
    }

    private func checkTrust() {
        let now = AXIsProcessTrusted()
        guard now != trusted else { return }
        trusted = now
        log("접근성 권한: \(now ? "허용됨" : "없음")")
        refreshMenu()
        onboarding?.update(trusted: now)
        if now {
            // 권한 없이 만든 옵저버는 동작하지 않으므로 다시 붙인다.
            watcher.attachToFrontmostApp()
        }
    }

    private func handle(_ reading: FocusReading, windowChanged: Bool) {
        guard enabled, trusted else { return }

        let kind: FocusKind
        let detail: String
        switch reading {
        case .element(let snapshot):
            kind = FocusClassifier.classify(snapshot)
            detail = "role=\(snapshot.role ?? "-") subrole=\(snapshot.subrole ?? "-")"
        case .noFocus:
            kind = .nonText
            detail = "포커스 없음"
        case .unavailable:
            kind = .unknown
            detail = "응답 없음"
        }

        var outcome = "유지"
        if policy.observe(kind, windowChanged: windowChanged) == .switchToEnglish {
            switch InputSource.switchToEnglish() {
            case .switched(let id): outcome = "영문 전환 → \(id)"
            case .alreadyEnglish: outcome = "이미 영문"
            case .failed: outcome = "전환 실패"
            }
        }
        log("[\(watcher.appName)] <\(watcher.lastTrigger)> \(detail)\(windowChanged ? " (창/탭 변경)" : "") → \(kind) → \(outcome)")
    }

    // MARK: - 메뉴

    private func refreshMenu() {
        guard let statusItem else { return }

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Input Latch")
            button.appearsDisabled = !(enabled && trusted)
        }

        let menu = NSMenu()

        let toggle = NSMenuItem(title: "자동 영문 전환", action: #selector(toggleEnabled), keyEquivalent: "")
        toggle.target = self
        toggle.state = enabled ? .on : .off
        menu.addItem(toggle)

        // 로그인 항목 등록은 .app 번들로 실행할 때만 가능하다.
        if Bundle.main.bundleIdentifier != nil {
            let login = NSMenuItem(title: "로그인 시 자동 실행", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
            login.target = self
            login.state = SMAppService.mainApp.status == .enabled ? .on : .off
            menu.addItem(login)
        }

        if !trusted {
            menu.addItem(.separator())
            let permission = NSMenuItem(
                title: "손쉬운 사용 권한 설정…",
                action: #selector(showOnboarding),
                keyEquivalent: ""
            )
            permission.target = self
            menu.addItem(permission)
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Input Latch 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    @objc private func toggleEnabled() {
        enabled.toggle()
        // 다시 켰을 때 현재 포커스를 새로 진입한 것으로 취급한다.
        policy = LatchPolicy()
        refreshMenu()
        if enabled { watcher.attachToFrontmostApp() }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "로그인 시 자동 실행을 변경하지 못했습니다"
            alert.informativeText = error.localizedDescription
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
        refreshMenu()
    }

    @objc private func showOnboarding() {
        let controller = onboarding ?? OnboardingWindowController()
        onboarding = controller
        controller.update(trusted: trusted)
        controller.present()
    }

    private func log(_ message: String) {
        guard verbose else { return }
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }
}
