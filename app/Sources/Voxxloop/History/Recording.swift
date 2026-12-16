import Foundation

/// The audio of one dictation that has been saved. Its history entry gets the same ID.
struct Recording: Equatable, Sendable, Identifiable {
    var id: UUID
    var details: RecordingDetails
}
