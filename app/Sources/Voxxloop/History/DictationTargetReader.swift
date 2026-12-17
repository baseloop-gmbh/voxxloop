/// Reads which app and window a dictation goes into, when recording starts.
@MainActor
protocol DictationTargetReader {
    func target() async -> DictationTarget?
}
