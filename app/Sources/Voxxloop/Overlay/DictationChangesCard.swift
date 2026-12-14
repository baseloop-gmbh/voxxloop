import SwiftUI

/// What cleanup changed in a dictation: the words taken out and put in, or what was said
/// next to the cleaned-up text when the mode wrote it in another language.
struct DictationChangesCard: View {
    let dictation: InsertedDictation
    var onClose: () -> Void = {}

    var body: some View {
        let segments = WordDiff.segments(from: dictation.transcript, to: dictation.text)
        let rewritten = WordDiff.isRewrite(segments)
        ChangesCard(
            name: String(localized: "Cleanup"),
            detail: rewritten ? dictation.modeName : nil,
            before: dictation.transcript,
            after: dictation.text,
            sideBySide: rewritten,
            beforeTitle: "Spoken",
            afterTitle: "Cleaned Up",
            onClose: onClose)
    }
}
