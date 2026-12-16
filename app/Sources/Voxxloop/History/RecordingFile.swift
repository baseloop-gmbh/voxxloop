import Foundation

/// A recording on disk, as the folder lists it.
struct RecordingFile: Equatable, Sendable {
    var url: URL
    var bytes: Int64
    var created: Date
}
