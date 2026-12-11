import Testing

@testable import Voxxloop

struct InstalledAppTests {
    @Test func everyAppOfTheBuiltInModesHasAName() {
        for bundleID in Mode.builtIn.flatMap(\.bundleIDs) {
            #expect(InstalledApp.knownNames[bundleID] != nil, "\(bundleID)")
        }
    }

    @Test func anAppThatIsNotInstalledIsShownByName() {
        let app = InstalledApp(bundleID: "de.baseloop.not-installed")
        #expect(!app.isInstalled)
        #expect(app.name == "de.baseloop.not-installed")
    }
}
