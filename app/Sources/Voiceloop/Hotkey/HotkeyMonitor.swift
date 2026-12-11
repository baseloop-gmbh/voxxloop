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
        updateFnKey(requestPermission: false)
    }

    /// Re-reads the shortcut after the user changed it.
    func refresh() {
        shortcutDescription = KeyboardShortcuts.getShortcut(for: .dictation)?.description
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
        let tap = FnKeyTap { [weak self] event in
            // The main queue keeps presses and releases in order.
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.handleFnKey(event) }
            }
        }
        guard tap.start() else { return false }
        fnTap = tap
        fnKeyStatus = .active
        return true
    }
}
