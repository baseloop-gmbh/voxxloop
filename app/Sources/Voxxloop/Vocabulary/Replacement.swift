import Foundation

/// A fixed correction applied after transcription: what the speech model writes for a
/// term, and how it should be written.
struct Replacement: Codable, Equatable, Hashable, Sendable, Identifiable {
    var id = UUID()
    var spoken: String
    var written: String
}
