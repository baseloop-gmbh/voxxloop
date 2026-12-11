import CoreGraphics
import Testing

@testable import Voxxloop

struct FnKeyTapTests {
    @Test func noPermissionMeansNoTapSoTheRetryKeepsGoing() {
        #expect(FnKeyTap.tapOptions(accessibility: false, inputMonitoring: false).isEmpty)
    }

    @Test func accessibilityAloneGivesAnActiveTap() {
        #expect(FnKeyTap.tapOptions(accessibility: true, inputMonitoring: false) == [.defaultTap])
    }

    @Test func inputMonitoringAloneGivesAListeningTap() {
        #expect(FnKeyTap.tapOptions(accessibility: false, inputMonitoring: true) == [.listenOnly])
    }

    @Test func theActiveTapIsTriedFirst() {
        #expect(FnKeyTap.tapOptions(accessibility: true, inputMonitoring: true) == [.defaultTap, .listenOnly])
    }
}
