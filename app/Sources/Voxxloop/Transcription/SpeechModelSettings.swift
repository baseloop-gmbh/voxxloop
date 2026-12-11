import AppKit
import Foundation
import Observation

/// Which speech model is chosen, and which are on disk.
@MainActor
@Observable
final class SpeechModelSettings {
    private static let key = "speechModel"

    var selectedID: String {
        didSet { defaults.set(selectedID, forKey: Self.key) }
    }
    /// IDs of the models that are fully downloaded.
    private(set) var installed: Set<String> = []

    let storageDirectory: URL
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard, storageDirectory: URL = SpeechModel.storageDirectory) {
        self.defaults = defaults
        self.storageDirectory = storageDirectory
        let stored = defaults.string(forKey: Self.key)
        selectedID = stored.flatMap(SpeechModel.model(id:))?.id ?? SpeechModel.default.id
    }

    var selected: SpeechModel {
        SpeechModel.model(id: selectedID) ?? .default
    }

    func refresh() {
        installed = Set(
            SpeechModel.all.map(\.id).filter {
                WhisperKitTranscriber.completedModelFolder(model: $0, in: storageDirectory) != nil
            })
    }

    /// Deletes a downloaded model. The chosen one stays.
    func delete(_ model: SpeechModel) {
        guard model.id != selectedID,
            let folder = WhisperKitTranscriber.completedModelFolder(model: model.id, in: storageDirectory)
        else { return }
        do {
            try FileManager.default.removeItem(at: folder)
            Log.transcription.info("Deleted speech model \(model.id, privacy: .public)")
        } catch {
            Log.transcription.error("Could not delete a model: \(error.localizedDescription, privacy: .public)")
        }
        refresh()
    }

    func showInFinder() {
        try? FileManager.default.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([storageDirectory])
    }
}
