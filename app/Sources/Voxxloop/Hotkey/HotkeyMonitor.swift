import AppKit
import KeyboardShortcuts
import Observation

/// Listens for the dictation keys: the shortcut the user chose (a Carbon hot key, no
/// permission needed) and, if switched on, the Fn/Globe key (an event tap). Taps and
/// holds of either become `HotkeyAction`s.
@MainActor
@Observable
final class HotkeyMonitor {
    static let fnKeyDefaultsKey = "useFnKey"

    /// The shortcut as shown to the user, for example "⌥Space", or `nil` if none is set.
    private(set) var shortcutDescription: String?
    /// The shortcut for writing from an instruction, for example "⌥⇧Space".
    private(set) var writeShortcutDescription: String?
    private(set) var fnKeyStatus: FnKeyStatus = .off

    var isFnKeyEnabled: Bool {
        didSet {
            guard isFnKeyEnabled != oldValue else { return }
            defaults.set(isFnKeyEnabled, forKey: Self.fnKeyDefaultsKey)
            updateFnKey(requestPermission: true)
        }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var shortcutTask: Task<Void, Never>?
    @ObservationIgnored private var writeShortcutTask: Task<Void, Never>?
    @ObservationIgnored private var insertLastTask: Task<Void, Never>?
    @ObservationIgnored private var writeGesture = HotkeyGesture()
    @ObservationIgnored private var fnTap: FnKeyTap?
    @ObservationIgnored private var fnRetryTask: Task<Void, Never>?
    @ObservationIgnored private var shortcutGesture = HotkeyGesture()
    @ObservationIgnored private var fnGesture = HotkeyGesture()
    @ObservationIgnored private var onAction: (@MainActor (HotkeyAction) -> Void)?
    @ObservationIgnored private var isRecording: @MainActor () -> Bool = { false }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isFnKeyEnabled = defaults.bool(forKey: Self.fnKeyDefaultsKey)
        refresh()
    }

    /// - Parameters:
    ///   - isRecording: Whether a dictation is recording, read on every key press.
    ///   - onAction: Called on the main actor; should not wait for the dictation.
    func start(isRecording: @escaping @MainActor () -> Bool, onAction: @escaping @MainActor (HotkeyAction) -> Void) {
        self.isRecording = isRecording
        self.onAction = onAction

        shortcutTask?.cancel()
        shortcutTask = Task { [weak self] in
            for await event in KeyboardShortcuts.events(for: .dictation) {
                self?.handleShortcut(event)
            }
        }
        writeShortcutTask?.cancel()
        writeShortcutTask = Task { [weak self] in
            for await event in KeyboardShortcuts.events(for: .write) {
                self?.handleWriteShortcut(event)
            }
        }
        insertLastTask?.cancel()
        insertLastTask = Task { [weak self] in
            for await event in KeyboardShortcuts.events(for: .insertLast) where event == .keyDown {
                self?.onAction?(.insertLast)
            }
        }
        updateFnKey(requestPermission: false)
    }

    /// The key to name when telling the user how to dictate: Fn only if it works right now.
    var keyToPress: String? { Self.keyToPress(fnKey: fnKeyStatus, shortcut: shortcutDescription) }

    static func keyToPress(fnKey: FnKeyStatus, shortcut: String?) -> String? {
        fnKey == .active ? "fn" : shortcut
    }

    /// Starts over with the Fn key if the permission it relies on is gone. Called when
    /// the access to other apps has changed.
    func checkFnKey() {
        guard let fnTap, !fnTap.isStillAllowed else { return }
        Log.hotkey.info("Fn key tap lost its permission")
        updateFnKey(requestPermission: false)
    }

    /// Re-reads the shortcuts after the user changed them.
    func refresh() {
        shortcutDescription = KeyboardShortcuts.getShortcut(for: .dictation)?.description
        writeShortcutDescription = KeyboardShortcuts.getShortcut(for: .write)?.description
    }

    /// Like the dictation shortcut, but the dictation it starts writes from an
    /// instruction. Stopping works with either key.
    private func handleWriteShortcut(_ event: KeyboardShortcuts.EventType) {
        let action =
            switch event {
            case .keyDown: writeGesture.press(at: .now, isRecording: isRecording())
            case .keyUp: writeGesture.release(at: .now)
            }
        if let action {
            onAction?(action == .start ? .startWriting : action)
        }
    }

    private func handleShortcut(_ event: KeyboardShortcuts.EventType) {
        let action =
            switch event {
            case .keyDown: shortcutGesture.press(at: .now, isRecording: isRecording())
            case .keyUp: shortcutGesture.release(at: .now)
            }
        if let action {
            onAction?(action)
        }
    }

    private func handleFnKey(_ event: FnKeyEvent) {
        let action =
            switch event {
            case .pressed: fnGesture.press(at: .now, isRecording: isRecording())
            case .released: fnGesture.release(at: .now)
            case .otherKey: fnGesture.interrupt()
            }
        if let action {
            onAction?(action)
        }
    }

    private func updateFnKey(requestPermission: Bool) {
        fnRetryTask?.cancel()
        fnRetryTask = nil
        fnTap?.stop()
        fnTap = nil
        fnGesture = HotkeyGesture()

        guard isFnKeyEnabled, onAction != nil else {
            fnKeyStatus = .off
            return
        }
        if startFnTap() {
            return
        }

        fnKeyStatus = .needsPermission
        if requestPermission {
            InputMonitoringPermission.request()
        }
        // Notice the permission without an app restart.
        fnRetryTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard let self, !Task.isCancelled else { return }
                if self.startFnTap() {
                    self.fnRetryTask = nil
                    return
                }
            }
        }
    }

    private func startFnTap() -> Bool {
        let tap = FnKeyTap(
            onEvent: { [weak self] event in
                // The main queue keeps presses and releases in order.
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { self?.handleFnKey(event) }
                }
            },
            onDisabled: { [weak self] in
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { self?.checkFnKey() }
                }
            })
        guard tap.start() else { return false }
        fnTap = tap
        fnKeyStatus = .active
        return true
    }
}
