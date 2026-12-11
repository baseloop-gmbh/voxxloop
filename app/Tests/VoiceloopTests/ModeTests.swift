import Testing

@testable import Voiceloop

struct ModeTests {
    @Test(arguments: ["com.mitchellh.ghostty", "com.superlogical.rex", "com.apple.Terminal", "com.googlecode.iterm2"])
    func terminalsUseTheTerminalMode(_ bundleID: String) {
        let mode = FrontmostAppModeResolver.mode(forBundleID: bundleID, in: Mode.builtIn, fallback: .standard)
        #expect(mode == .terminal)
        #expect(mode.insertion == .type)
    }

    @Test(arguments: ["com.apple.TextEdit", nil] as [String?])
    func everythingElseUsesTheDefaultMode(_ bundleID: String?) {
        let mode = FrontmostAppModeResolver.mode(forBundleID: bundleID, in: Mode.builtIn, fallback: .standard)
        #expect(mode == .standard)
        #expect(mode.insertion == .paste)
    }

    @Test func overlayNamesOnlyModesOtherThanTheDefault() {
        #expect(OverlayLabel.text(for: .recording, mode: .terminal) == Mode.terminal.name)
        #expect(OverlayLabel.text(for: .transcribing, mode: .terminal) == Mode.terminal.name)
        #expect(OverlayLabel.text(for: .recording, mode: .standard) == nil)
        #expect(OverlayLabel.text(for: .idle, mode: .terminal) == nil)
        #expect(OverlayLabel.text(for: .failed("Nope."), mode: .terminal) == "Nope.")
        #expect(OverlayLabel.text(for: .cancelled, mode: nil) != nil)
    }
}
