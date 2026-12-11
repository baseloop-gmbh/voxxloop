import Carbon.HIToolbox
import Testing

@testable import Voiceloop

struct KeyCodeLookupTests {
    /// V sits on the same key in QWERTY, QWERTZ and AZERTY, the layouts of this
    /// machine and of CI. Other layouts are checked by hand.
    @Test func findsVOnLatinLayouts() {
        #expect(KeyCodeLookup.keyCode(for: "v") == CGKeyCode(kVK_ANSI_V))
    }

    @Test func returnsNilForACharacterWithoutAKey() {
        #expect(KeyCodeLookup.keyCode(for: "😀") == nil)
    }
}
