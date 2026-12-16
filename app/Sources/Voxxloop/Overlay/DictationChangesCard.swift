import SwiftUI

/// What changed in a dictation. After cleanup: what was said on the left with the words
/// taken out marked, the cleaned-up text on the right with the words put in marked, divided
/// by a hairline. Where the mode wrote in another language, the two texts stand as they are,
/// under its name. After a spoken correction: one text with both marks, as after a quick
/// action.
struct DictationChangesCard: View {
    let changes: DictationChanges
    var onClose: () -> Void = {}

    var body: some View {
        if changes.isCorrection {
            ChangesCard(
                name: String(localized: "Correction"),
                before: changes.before,
                after: changes.after,
                onClose: onClose)
        } else {
            ChangesCard(
                name: String(localized: "Cleanup"),
                detail: changes.modeName,
                before: changes.before,
                after: changes.after,
                inColumns: true,
                beforeTitle: "Spoken",
                afterTitle: "Cleaned Up",
                onClose: onClose)
        }
    }
}
