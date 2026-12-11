import Foundation
import Observation

/// Notices when Accessibility access is granted, without an app restart. Polls only
/// while access is missing, so it costs nothing once granted.
@MainActor
@Observable
final class PermissionMonitor {
    private(set) var isAccessibilityGranted: Bool
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private let check: @MainActor () -> Bool

    init(check: @escaping @MainActor () -> Bool = { AccessibilityPermission.isGranted }) {
        self.check = check
        self.isAccessibilityGranted = check()
    }

    func startMonitoring(interval: Duration = .seconds(2)) {
        guard !isAccessibilityGranted, pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard let self else { return }
                if self.check() {
                    self.isAccessibilityGranted = true
                    self.pollTask = nil
                    return
                }
            }
        }
    }
}
