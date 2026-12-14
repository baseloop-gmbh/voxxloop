import ApplicationServices
import CoreGraphics
import Foundation

/// Takes the keys of the action list from the frontmost app with a Quartz event tap,
/// and reports when the modifiers of the quick action key are let go. It exists only
/// while the list is open; every other key passes through unchanged.
///
/// A tap and not hot keys, because the keys depend on what is held, not on an exact
/// combination, and because only a tap sees modifiers being released. It runs on its
/// own thread, as `FnKeyTap` does.
final class ActionListKeyTap: @unchecked Sendable {
    // @unchecked: `port` and `runLoop` are written before the thread starts and read
    // only by `stop()`; `hasReleased` is touched only on the tap thread.
    private let keyCode: Int
    private let modifiers: CGEventFlags
    private let onKey: @Sendable (ActionListKey) -> Void
    private var port: CFMachPort?
    private var runLoop: CFRunLoop?
    private var hasReleased = false

    /// - Parameters:
    ///   - keyCode: The key of the quick action key.
    ///   - modifiers: Its modifiers. The list is open for as long as all are held.
    init(keyCode: Int, modifiers: CGEventFlags, onKey: @escaping @Sendable (ActionListKey) -> Void) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.onKey = onKey
    }

    /// Whether these modifiers are all down right now.
    static func areHeld(_ modifiers: CGEventFlags) -> Bool {
        CGEventSource.flagsState(.combinedSessionState).isSuperset(of: modifiers)
    }

    /// Returns `false` without Accessibility access or if macOS refused the tap. Keys
    /// can only be taken from other apps by an active tap.
    func start() -> Bool {
        guard port == nil else { return true }
        guard AXIsProcessTrusted() else { return false }
        let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue) | CGEventMask(1 << CGEventType.keyDown.rawValue)
        guard
            let port = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: mask,
                callback: actionListKeyTapCallback,
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            )
        else {
            Log.hotkey.error("Action list key tap could not be created")
            return false
        }
        self.port = port

        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [self] in
            runTapLoop(signalling: ready)
        }
        thread.name = "voxxloop.action-list-key-tap"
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

    /// Returns whether the event is kept from the frontmost app.
    fileprivate func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let port {
                CGEvent.tapEnable(tap: port, enable: true)
            }
            return false
        case .flagsChanged:
            if !hasReleased, !event.flags.isSuperset(of: modifiers) {
                hasReleased = true
                onKey(.released)
            }
            return false
        case .keyDown:
            // voxxloop's own keystrokes, such as the Cmd+V that inserts a result.
            guard event.getIntegerValueField(.eventSourceUserData) != CommandKeystroke.marker, !hasReleased else {
                return false
            }
            let shift = event.flags.contains(.maskShift) && !modifiers.contains(.maskShift)
            let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
            guard let key = ActionListKey(keyCode: code, shift: shift, quickKey: keyCode) else { return false }
            // A key that is held down repeats; one press is one step.
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                onKey(key)
            }
            return true
        default:
            return false
        }
    }
}

private func actionListKeyTapCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if let userInfo, Unmanaged<ActionListKeyTap>.fromOpaque(userInfo).takeUnretainedValue().handle(type, event) {
        return nil
    }
    return Unmanaged.passUnretained(event)
}
