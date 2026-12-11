import AppKit
import ApplicationServices
import InputLatchCore

enum FocusReading {
    case element(FocusSnapshot)
    /// 앱은 응답했지만 포커스된 요소가 없음.
    case noFocus
    /// 앱이 접근성 질의에 응답하지 않음(권한 없음, 미구현, 타임아웃 등).
    case unavailable
}

/// 맨 앞 앱의 포커스 요소 변화를 접근성 API로 감시한다.
@MainActor
final class FocusWatcher {
    /// 두 번째 인자는 직전 판정 이후 포커스된 창이나 그 제목이 바뀌었는지(앱·창·탭 전환).
    var onFocus: ((FocusReading, Bool) -> Void)?

    private(set) var appName = "?"
    /// 마지막 판정을 일으킨 이벤트 이름 (진단 로그용).
    private(set) var lastTrigger = "-"

    private var observer: AXObserver?
    private var appElement: AXUIElement?
    private var lastWindow: AXUIElement?
    /// 같은 창 안의 탭 전환을 알아내기 위한 창 제목. 비교에만 쓰고 기록하지 않는다.
    private var lastWindowTitle: String?
    private var usesWindowTitle = true
    /// 앱에 새로 붙은 직후에는 첫 판정을 창 변경으로 취급한다.
    private var windowDirty = true
    private var pending: DispatchWorkItem?
    private var activationToken: NSObjectProtocol?

    /// 앱 전환 직후에는 포커스 요소가 잠깐 비어 보일 수 있어, 이벤트를 모아서 한 번만 판정한다.
    private let debounce: TimeInterval = 0.08

    func start() {
        activationToken = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.attachToFrontmostApp() }
        }
        attachToFrontmostApp()
    }

    func attachToFrontmostApp() {
        detach()
        lastWindow = nil
        lastWindowTitle = nil
        windowDirty = true

        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else { return }

        let pid = app.processIdentifier
        appName = app.localizedName ?? "pid \(pid)"
        usesWindowTitle = TabDetection.usesWindowTitle(bundleID: app.bundleIdentifier)

        let element = AXUIElementCreateApplication(pid)
        // 응답 없는 앱 때문에 메인 스레드가 오래 막히지 않도록 한다.
        AXUIElementSetMessagingTimeout(element, 0.3)
        // Electron 앱은 이 속성을 켜야 접근성 트리를 노출한다. 다른 앱에서는 무시된다.
        AXUIElementSetAttributeValue(element, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        appElement = element

        var created: AXObserver?
        if AXObserverCreate(pid, focusChangedCallback, &created) == .success, let created {
            let refcon = Unmanaged.passUnretained(self).toOpaque()
            for name in [kAXFocusedUIElementChangedNotification, kAXFocusedWindowChangedNotification] {
                AXObserverAddNotification(created, element, name as CFString, refcon)
            }
            CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .commonModes)
            observer = created
        }

        scheduleEvaluation(trigger: "앱 활성화")
    }

    fileprivate func scheduleEvaluation(trigger: String) {
        lastTrigger = trigger
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.evaluate() }
        }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + debounce, execute: item)
    }

    private func evaluate() {
        pending = nil
        onFocus?(readFocus(), consumeWindowChange())
    }

    private func consumeWindowChange() -> Bool {
        var changed = windowDirty
        windowDirty = false

        // 창을 읽지 못한 경우는 변경으로 치지 않는다 (일시적 실패로 한글이 풀리는 것을 막는다).
        guard let appElement else { return changed }
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return changed }

        let window = value as! AXUIElement
        if let lastWindow, !CFEqual(lastWindow, window) { changed = true }
        lastWindow = window

        // 탭 전환은 창이 그대로라서 위 비교로는 잡히지 않는다. 브라우저·에디터·터미널 모두
        // 탭을 바꾸면 창 제목이 바뀌므로, 포커스 이벤트가 온 시점의 제목을 직전과 비교한다.
        // (제목 변경 자체를 구독하지는 않는다. 입력 도중 제목만 바뀌는 경우에 전환되면 안 된다.)
        if usesWindowTitle, let title = stringAttribute(window, kAXTitleAttribute) {
            if let lastWindowTitle, lastWindowTitle != title { changed = true }
            lastWindowTitle = title
        }
        return changed
    }

    private func detach() {
        pending?.cancel()
        pending = nil
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        appElement = nil
    }

    private func readFocus() -> FocusReading {
        guard let appElement else { return .unavailable }

        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(appElement, kAXFocusedUIElementAttribute as CFString, &value)
        switch error {
        case .success:
            guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return .noFocus }
            return .element(snapshot(of: value as! AXUIElement))
        case .noValue:
            return .noFocus
        default:
            return .unavailable
        }
    }

    private func snapshot(of element: AXUIElement) -> FocusSnapshot {
        var settable: DarwinBoolean = false
        AXUIElementIsAttributeSettable(element, kAXValueAttribute as CFString, &settable)

        var range: CFTypeRef?
        let hasRange = AXUIElementCopyAttributeValue(
            element, kAXSelectedTextRangeAttribute as CFString, &range
        ) == .success

        return FocusSnapshot(
            role: stringAttribute(element, kAXRoleAttribute),
            subrole: stringAttribute(element, kAXSubroleAttribute),
            isValueSettable: settable.boolValue,
            hasSelectedTextRange: hasRange
        )
    }

    private func stringAttribute(_ element: AXUIElement, _ name: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? String
    }
}

/// AXObserver 콜백. 런루프 소스를 메인 런루프에 붙였으므로 항상 메인 스레드에서 불린다.
private func focusChangedCallback(
    _ observer: AXObserver,
    _ element: AXUIElement,
    _ notification: CFString,
    _ refcon: UnsafeMutableRawPointer?
) {
    guard let refcon else { return }
    let watcher = Unmanaged<FocusWatcher>.fromOpaque(refcon).takeUnretainedValue()
    let name = notification as String
    MainActor.assumeIsolated { watcher.scheduleEvaluation(trigger: name) }
}
