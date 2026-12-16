import ApplicationServices
import Carbon.HIToolbox
import CoreGraphics
import Foundation

/// Watches the Fn/Globe key with a Quartz event tap. Carbon hot keys cannot see Fn on
/// its own. The tap only observes: every event passes through unchanged.
///
/// The tap runs on its own thread, so a busy main thread never delays keyboard input
/// for the whole system.
final class FnKeyTap: @unchecked Sendable {
    // @unchecked: `port`, `kind` and `runLoop` are written before the thread starts and read
    // only by `stop()`; `isFnDown` is touched only on the tap thread.
    private let onEvent: @Sendable (FnKeyEvent) -> Void
    private let onDisabled: @Sendable () -> Void
    private var kind: CGEventTapOptions?
    private var port: CFMachPort?
    private var runLoop: CFRunLoop?
    private var isFnDown = false

    /// - Parameter onDisabled: macOS stopped the tap. It was started again, but the
    ///   permission it needs may be gone.
    init(onEvent: @escaping @Sendable (FnKeyEvent) -> Void, onDisabled: @escaping @Sendable () -> Void = {}) {
        self.onEvent = onEvent
        self.onDisabled = onDisabled
    }

    /// The kinds of tap to try, given the permissions the app has. An active tap needs
    /// Accessibility for all apps; a listening tap needs Input Monitoring. With access to
    /// chosen apps only, macOS creates an active tap that never saw the key in tests.
    /// macOS creates a listening tap even without Input Monitoring but never delivers
    /// key events to it, so it is tried only when the permission is there. Otherwise the
    /// tap would look ready and stay deaf after the user grants Accessibility.
    static func tapOptions(accessibility: Bool, inputMonitoring: Bool) -> [CGEventTapOptions] {
        (accessibility ? [.defaultTap] : []) + (inputMonitoring ? [.listenOnly] : [])
    }

    private static func allowedOptions() -> [CGEventTapOptions] {
        tapOptions(
            accessibility: AccessibilityPermission.access == .allApps,
            inputMonitoring: InputMonitoringPermission.isGranted)
    }

    /// Whether macOS still delivers the key to this tap. A tap whose permission was taken
    /// away stays in place and looks as if it worked.
    var isStillAllowed: Bool {
        kind.map { Self.allowedOptions().contains($0) } ?? false
    }

    /// Returns `false` if a permission is missing or macOS refused the tap.
    func start() -> Bool {
        guard port == nil else { return true }
        let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue) | CGEventMask(1 << CGEventType.keyDown.rawValue)
        let info = Unmanaged.passUnretained(self).toOpaque()

        var created: CFMachPort?
        for options in Self.allowedOptions() {
            created = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: options,
                eventsOfInterest: mask,
                callback: fnKeyTapCallback,
                userInfo: info
            )
            if created != nil {
                kind = options
                let kind = options == .defaultTap ? "active" : "listening"
                Log.hotkey.info("Fn key tap created (\(kind, privacy: .public))")
                break
            }
        }
        guard let port = created else {
            Log.hotkey.error("Fn key tap could not be created")
            return false
        }
        self.port = port

        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [self] in
            runTapLoop(signalling: ready)
        }
        thread.name = "voxxloop.fn-key-tap"
        thread.qualityOfService = .userInteractive
        thread.start()
        ready.wait()
        return true
    }

    /// Runs on the tap thread until `stop()`.
    private func runTapLoop(signalling ready: DispatchSemaphore) {
        guard let port, let source = CFMachPortCreateRunLoopSource(nil, port, 0) else {
            ready.signal()
            return
        }
        runLoop = CFRunLoopGetCurrent()
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        ready.signal()
        CFRunLoopRun()
    }

    func stop() {
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        CFMachPortInvalidate(port)
        if let runLoop {
            CFRunLoopStop(runLoop)
        }
        self.port = nil
        runLoop = nil
    }

    fileprivate func handle(_ type: CGEventType, _ event: CGEvent) {
        // voxxloop's own keystrokes, such as the Cmd+C that reads the selection.
        if type == .keyDown || type == .flagsChanged,
            event.getIntegerValueField(.eventSourceUserData) == CommandKeystroke.marker
        {
            return
        }
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let port {
                CGEvent.tapEnable(tap: port, enable: true)
            }
            Log.hotkey.info("Fn key tap re-enabled")
            onDisabled()
        case .flagsChanged:
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            if keyCode == kVK_Function {
                let down = event.flags.contains(.maskSecondaryFn)
                guard down != isFnDown else { return }
                isFnDown = down
                onEvent(down ? .pressed : .released)
            } else if isFnDown {
                onEvent(.otherKey)
            }
        case .keyDown:
            if isFnDown {
                onEvent(.otherKey)
            }
        default:
            break
        }
    }
}

private func fnKeyTapCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if let userInfo {
        Unmanaged<FnKeyTap>.fromOpaque(userInfo).takeUnretainedValue().handle(type, event)
    }
    return Unmanaged.passUnretained(event)
}
