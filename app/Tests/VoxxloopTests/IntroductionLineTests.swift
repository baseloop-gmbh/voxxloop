import Testing

@testable import Voxxloop

struct IntroductionLineTests {
    @Test(arguments: [
        "Hier ist die bereinigte Fassung:", "Hier ist die Mail, bereinigt:",
        "Hier ist die Aufbereitung deiner Nachricht:", "Here is the cleaned text:", "**Cleaned-up version:**",
    ])
    func aLineAboutTheWorkIsRemoved(_ line: String) {
        let output = "\(line)\n\nSchau dir die Liste an.\n\nDanach passt das."
        #expect(
            IntroductionLine.removed(from: output, sources: ["schau dir die liste an danach passt das"])
                == "Schau dir die Liste an.\n\nDanach passt das.")
    }

    @Test func aDictatedHeadingStays() {
        let output = "Hier ist die überarbeitete Planung:\n\nAm Montag geht es los."
        #expect(
            IntroductionLine.removed(
                from: output, sources: ["hier ist äh die überarbeitete Planung am Montag geht es los"])
                == output)
    }

    @Test func aGreetingOrAListTitleStays() {
        for output in ["Hallo zusammen:\n\nDas Audit ist durch.", "Results:\n- twelve pages\n- two lists"] {
            #expect(IntroductionLine.removed(from: output, sources: ["etwas anderes"]) == output)
        }
    }

    @Test func aTextThatIsOnlyOneLineStays() {
        let output = "Die bereinigte Liste:"
        #expect(IntroductionLine.removed(from: output, sources: []) == output)
    }
}
