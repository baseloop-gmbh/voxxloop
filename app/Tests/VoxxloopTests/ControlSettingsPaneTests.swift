import Foundation
import Testing

@testable import Voxxloop

struct ControlSettingsPaneTests {
    @Test(arguments: [
        (14, 0, ControlSettingsPane.accessibility), (26, 4, .accessibility), (27, 0, .deviceControl),
        (27, 2, .deviceControl), (27, 3, .protectionOverride), (28, 0, .protectionOverride),
    ])
    func followsTheMacOSVersion(_ major: Int, _ minor: Int, _ expected: ControlSettingsPane) {
        let version = OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: 0)
        #expect(ControlSettingsPane.pane(for: version) == expected)
    }

    /// The constants are looked up by name, so a typing error would only show at run time.
    @Test func theCheckForSingleAppsIsThereSinceMacOS27_3() {
        #expect((TrustCheck.allApps != nil) == (ControlSettingsPane.current == .protectionOverride))
    }
}
