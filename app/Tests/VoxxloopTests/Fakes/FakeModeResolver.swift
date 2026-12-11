@testable import Voxxloop

@MainActor
final class FakeModeResolver: ModeResolver {
    var mode: Mode

    init(mode: Mode = .standard) {
        self.mode = mode
    }

    func currentMode() -> Mode { mode }
    func automaticMode() -> Mode { mode }
}
