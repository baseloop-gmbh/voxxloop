/// A spoken correction for a quick action is recorded and transcribed like a dictation,
/// with the same keys, sounds and glow.
extension DictationController: SpokenInput {
    func finishListening() async {
        guard isListeningForAction else { return }
        await stop()
    }
}
