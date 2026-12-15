import SwiftUI

/// What cleanup changed in a dictation: what was said on the left with the words taken
/// out marked, the cleaned-up text on the right with the words put in marked, divided by
/// a hairline. Where the mode wrote in another language, the two texts stand as they
/// are, under its name.
struct DictationChangesCard: View {
    let dictation: InsertedDictation
    var onClose: () -> Void = {}

    var body: some View {
        ChangesCard(
            name: String(localized: "Cleanup"),
            detail: dictation.modeName,
            before: dictation.transcript,
            after: dictation.text,
            inColumns: true,
            beforeTitle: "Spoken",
            afterTitle: "Cleaned Up",
            onClose: onClose)
    }
}
