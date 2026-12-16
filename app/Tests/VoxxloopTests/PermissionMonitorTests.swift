import Testing

@testable import Voxxloop

@MainActor
struct PermissionMonitorTests {
    private final class Answer {
        var access: ControlAccess
        init(_ access: ControlAccess) { self.access = access }
    }

    private func wait(until condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    @Test func noticesAGrant() async {
        let answer = Answer(.notAllowed)
        let monitor = PermissionMonitor(check: { answer.access })
        monitor.startMonitoring(interval: .milliseconds(5))
        answer.access = .allApps
        await wait { monitor.access == .allApps }
        #expect(monitor.access == .allApps)
    }

    @Test func reportsOnlyChanges() {
        let answer = Answer(.allApps)
        let monitor = PermissionMonitor(check: { answer.access })
        var changes = 0
        monitor.onChange = { changes += 1 }
        monitor.refresh()
        #expect(changes == 0)
        answer.access = .chosenApps
        monitor.refresh()
        monitor.refresh()
        #expect(changes == 1)
    }

    /// On macOS 27.3 "Choose Apps" comes first for many, and the guide must not take that
    /// for done nor miss the full grant that follows.
    @Test func aPageThatIsOpenSeesEveryChange() async {
        let answer = Answer(.notAllowed)
        let monitor = PermissionMonitor(check: { answer.access })
        let watching = Task { await monitor.watch(interval: .milliseconds(5)) }
        defer { watching.cancel() }
        for access in [ControlAccess.chosenApps, .allApps, .notAllowed] {
            answer.access = access
            await wait { monitor.access == access }
            #expect(monitor.access == access)
        }
    }
}
