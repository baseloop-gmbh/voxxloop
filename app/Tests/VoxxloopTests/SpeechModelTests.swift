import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct SpeechModelTests {
    private func temporaryDirectory() throws -> URL {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Lays out a model folder the way WhisperKit's download does.
    private func makeModelFolder(_ name: String, in storage: URL, complete: Bool) throws -> URL {
        let folder = storage.appending(path: "models/argmaxinc/whisperkit-coreml/\(name)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(
            at: folder.appending(path: "AudioEncoder.mlmodelc"), withIntermediateDirectories: true)
        if complete {
            try Data().write(to: folder.appending(path: ".voxxloop-download-complete"))
        }
        return folder
    }

    @Test func theDefaultIsTheFirstAndIDsAreUnique() {
        #expect(SpeechModel.all.first == .default)
        #expect(Set(SpeechModel.all.map(\.id)).count == SpeechModel.all.count)
    }

    /// WhisperKit finds a model by the end of its folder name, so no ID may end another.
    @Test func noModelIDEndsAnother() {
        for model in SpeechModel.all {
            for other in SpeechModel.all where other != model {
                #expect(!("openai_whisper-" + other.id).hasSuffix("-" + model.id))
            }
        }
    }

    @Test func onlyCompletedDownloadsCountAsInstalled() throws {
        let storage = try temporaryDirectory()
        _ = try makeModelFolder("openai_whisper-small", in: storage, complete: true)
        _ = try makeModelFolder("openai_whisper-base", in: storage, complete: false)
        let settings = SpeechModelSettings(
            defaults: UserDefaults(suiteName: UUID().uuidString)!, storageDirectory: storage)

        settings.refresh()

        #expect(settings.installed == ["small"])
    }

    @Test func theChosenModelIsNeverDeleted() throws {
        let storage = try temporaryDirectory()
        let small = try makeModelFolder("openai_whisper-small", in: storage, complete: true)
        let base = try makeModelFolder("openai_whisper-base", in: storage, complete: true)
        let settings = SpeechModelSettings(
            defaults: UserDefaults(suiteName: UUID().uuidString)!, storageDirectory: storage)
        settings.selectedID = SpeechModel.small.id

        settings.delete(.small)
        settings.delete(.base)

        #expect(FileManager.default.fileExists(atPath: small.path))
        #expect(!FileManager.default.fileExists(atPath: base.path))
        #expect(settings.installed == ["small"])
    }

    @Test func anUnknownStoredModelFallsBackToTheDefault() throws {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        defaults.set("tiny", forKey: "speechModel")
        #expect(SpeechModelSettings(defaults: defaults).selectedID == SpeechModel.default.id)
    }
}
