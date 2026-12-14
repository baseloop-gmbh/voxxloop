import SwiftUI

/// What cleanup changed in a dictation: what was said on the left with the words taken
/// out marked, the cleaned-up text on the right with the words put in marked. Where the
/// mode wrote in another language, the two texts stand as they are.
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
            layout: rewritten ? .plainColumns : .columns,
            beforeTitle: "Spoken",
            afterTitle: "Cleaned Up",
            onClose: onClose)
    }
}
