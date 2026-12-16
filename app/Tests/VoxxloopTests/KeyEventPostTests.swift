import CoreGraphics
import Testing

@testable import Voxxloop

struct KeyEventPostTests {
    @Test func avoidsTheHIDTapOnlyWithAccessToChosenApps() {
        #expect(KeyEventPost.location(for: .chosenApps) == .cgSessionEventTap)
        #expect(KeyEventPost.location(for: .allApps) == .cghidEventTap)
    }
}
