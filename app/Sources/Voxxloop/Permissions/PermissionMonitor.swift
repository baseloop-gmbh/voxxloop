import Foundation
import Observation

/// Notices when the user allows voxxloop to control other apps, without an app restart.
/// Polls only while nothing is allowed, or while a page that shows the state is open, so
/// it costs nothing once granted.
@MainActor
@Observable
final class PermissionMonitor {
    private(set) var access: ControlAccess
    @ObservationIgnored var onChange: (@MainActor () -> Void)?
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private let check: @MainActor () -> ControlAccess

    init(check: @escaping @MainActor () -> ControlAccess = { AccessibilityPermission.access }) {
        self.check = check
        self.access = check()
    }

    func refresh() {
        let current = check()
        guard current != access else { return }
        access = current
        onChange?()
    }

    /// Runs until something is allowed.
    func startMonitoring(interval: Duration = .seconds(2)) {
        refresh()
        guard access == .notAllowed, pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard let self else { return }
                self.refresh()
                if self.access != .notAllowed {
                    self.pollTask = nil
                    return
                }
            }
        }
    }

    /// Keeps the state up to date for a page that shows it, until the task is cancelled.
    func watch(interval: Duration = .seconds(1)) async {
        while !Task.isCancelled {
            refresh()
            try? await Task.sleep(for: interval)
        }
    }
}
