import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct ModeTests {
    @Test(arguments: ["com.mitchellh.ghostty", "com.superlogical.rex", "com.apple.Terminal", "com.googlecode.iterm2"])
    func terminalsUseTheTerminalMode(_ bundleID: String) {
        let mode = ModeStore(file: nil).mode(forBundleID: bundleID)
        #expect(mode.id == Mode.terminal.id)
        #expect(mode.insertion == .type)
        #expect(!mode.polish)
    }

    @Test(arguments: [
        ("com.microsoft.Outlook", "email"), ("com.apple.mail", "email"), ("com.tinyspeck.slackmacgap", "message"),
        ("com.microsoft.VSCode", "agent-prompt"), ("com.todesktop.230313mzl4w4u92", "agent-prompt"),
    ])
    func builtInModesCoverTheirApps(_ bundleID: String, _ modeID: String) {
        #expect(ModeStore(file: nil).mode(forBundleID: bundleID).id == modeID)
    }

    @Test(arguments: ["com.apple.TextEdit", nil] as [String?])
    func everythingElseUsesTheDefaultMode(_ bundleID: String?) {
        let mode = ModeStore(file: nil).mode(forBundleID: bundleID)
        #expect(mode.isDefault)
        #expect(mode.insertion == .paste)
    }

    @Test func builtInModesHaveUniqueIDsAndApps() {
        #expect(Set(Mode.builtIn.map(\.id)).count == Mode.builtIn.count)
        let apps = Mode.builtIn.flatMap(\.bundleIDs)
        #expect(Set(apps).count == apps.count)
    }

    @Test func modesSurviveARestart() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "modes-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = ModeStore(file: JSONFile(url: url))
        var added = store.add()
        added.name = "Notes"
        added.bundleIDs = ["com.apple.Notes"]
        store.update(added)

        let reloaded = ModeStore(file: JSONFile(url: url))
        #expect(reloaded.modes.count == Mode.builtIn.count + 1)
        #expect(reloaded.mode(forBundleID: "com.apple.Notes").name == "Notes")
    }

    @Test func anAppBelongsToOneModeOnly() throws {
        let store = ModeStore(file: nil)
        var raw = try #require(store.mode(id: Mode.raw.id))
        raw.bundleIDs = ["com.mitchellh.ghostty"]
        store.update(raw)

        #expect(store.mode(forBundleID: "com.mitchellh.ghostty").id == Mode.raw.id)
        #expect(store.mode(id: Mode.terminal.id)?.bundleIDs.contains("com.mitchellh.ghostty") == false)
    }

    @Test func theDefaultModeStaysAndHasNoApps() {
        let store = ModeStore(file: nil)
        store.delete(id: Mode.defaultID)
        var standard = store.defaultMode
        standard.bundleIDs = ["com.apple.TextEdit"]
        store.update(standard)

        #expect(store.mode(id: Mode.defaultID) != nil)
        #expect(store.defaultMode.bundleIDs.isEmpty)
    }

    @Test func deletingAModeHandsItsAppsToTheDefault() {
        let store = ModeStore(file: nil)
        store.delete(id: Mode.email.id)
        #expect(store.mode(forBundleID: "com.apple.mail").isDefault)
    }

    @Test func aMenuChoiceAppliesToTheNextDictationOnly() {
        let resolver = FrontmostAppModeResolver(store: ModeStore(file: nil), frontmostBundleID: { "com.apple.mail" })
        #expect(resolver.automaticMode().id == Mode.email.id)

        resolver.overrideID = Mode.raw.id
        #expect(resolver.currentMode().id == Mode.raw.id)
        #expect(resolver.currentMode().id == Mode.email.id)
    }

    @Test func overlayNamesOnlyModesOtherThanTheDefault() {
        #expect(OverlayLabel.text(for: .recording, mode: .terminal) == Mode.terminal.name)
        #expect(OverlayLabel.text(for: .transcribing, mode: .terminal) == Mode.terminal.name)
        #expect(OverlayLabel.text(for: .recording, mode: .standard) == nil)
        #expect(OverlayLabel.text(for: .idle, mode: .terminal) == nil)
        #expect(OverlayLabel.text(for: .failed("Nope."), mode: .terminal) == "Nope.")
        #expect(OverlayLabel.text(for: .cancelled, mode: nil) != nil)
    }

    @Test func overlaySaysWhenADictationWrites() {
        #expect(OverlayLabel.text(for: .recording, mode: .standard, writing: true) == "Write")
        #expect(OverlayLabel.text(for: .recording, mode: .email, writing: true) == "Write · " + Mode.email.name)
    }

    @Test func modesSavedBeforeStylesExistedStillLoad() throws {
        let old =
            #"[{"id":"default","name":"Default","bundleIDs":[],"insertion":"paste","polish":true,"instructions":"Tidy.","contextUse":"instruction"}]"#
        let modes = try JSONDecoder().decode([Mode].self, from: Data(old.utf8))
        #expect(modes.first?.instructions == "Tidy.")
        #expect(modes.first?.style == "")
        #expect(modes.first?.example == "")
    }

    @Test func modesSavedBeforeBackendsExistedUseTheBackendInTheSettings() throws {
        let old =
            #"[{"id":"default","name":"Default","bundleIDs":[],"insertion":"paste","polish":true,"instructions":"Tidy.","contextUse":"instruction"}]"#
        let modes = try JSONDecoder().decode([Mode].self, from: Data(old.utf8))
        #expect(modes.first?.cleanupBackend == nil)
        #expect(modes.first?.cleanupModel == "")
        #expect(modes.first?.cleanupTimeout == nil)
        #expect(Mode.builtIn.allSatisfy { $0.cleanupBackend == nil })
    }

    @Test func aModeKeepsItsOwnBackend() throws {
        var mode = Mode.message
        mode.cleanupBackend = .localMLX
        let data = try JSONEncoder().encode(mode)
        #expect(String(decoding: data, as: UTF8.self).contains(#""cleanupBackend":"local-mlx""#))
        #expect(try JSONDecoder().decode(Mode.self, from: data) == mode)
    }

    @Test func aBackendThisVersionDoesNotKnowIsIgnored() throws {
        let later =
            #"{"id":"default","name":"Default","bundleIDs":[],"insertion":"paste","polish":true,"cleanupBackend":"some-later-backend","instructions":"Tidy.","contextUse":"instruction"}"#
        let mode = try JSONDecoder().decode(Mode.self, from: Data(later.utf8))
        #expect(mode.cleanupBackend == nil)
        #expect(mode.instructions == "Tidy.")
    }

    @Test func styleSurvivesARestart() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "modes-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = ModeStore(file: JSONFile(url: url))
        var email = try #require(store.mode(id: Mode.email.id))
        email.style = "Viele Grüße, Lars"
        store.update(email)

        #expect(ModeStore(file: JSONFile(url: url)).mode(id: Mode.email.id)?.style == "Viele Grüße, Lars")
    }

    @Test func theModelAndTheTimeForCleanupAreSaved() throws {
        var mode = Mode.email
        mode.cleanupModel = "claude-sonnet-5-5"
        mode.cleanupTimeout = 10
        #expect(try JSONDecoder().decode(Mode.self, from: JSONEncoder().encode(mode)) == mode)

        // A time that is no choice, from an edited file.
        mode.cleanupTimeout = 7
        #expect(try JSONDecoder().decode(Mode.self, from: JSONEncoder().encode(mode)).cleanupTimeout == nil)
    }
}
