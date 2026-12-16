/// What became of the audio of a dictation before it was transcribed.
enum RecordingSaveResult: Equatable, Sendable {
    case saved(Recording)
    /// The user does not keep audio.
    case off
    /// Too little disk space is left to keep more audio.
    case lowDiskSpace
    /// It could not be written. The dictation goes on without it.
    case failed
}
