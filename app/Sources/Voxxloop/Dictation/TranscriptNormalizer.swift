import Foundation

/// Turns raw speech model output into text that can be inserted.
enum TranscriptNormalizer {
    /// Removes non-speech markers, collapses runs of spaces and trims surrounding
    /// whitespace and line breaks, so that a trailing newline never submits anything.
    ///
    /// Square-bracket markers such as `[BLANK_AUDIO]` are removed everywhere. A transcript
    /// that consists only of a parenthesised or starred marker such as `(music)` or
    /// `*coughs*` counts as empty; elsewhere parentheses are kept, since they can be real text.
    static func normalize(_ raw: String) -> String {
        var text = raw.replacingOccurrences(of: #"\[[^\]]*\]"#, with: " ", options: .regularExpression)
        text = text.replacingOccurrences(of: #"[ \t]{2,}"#, with: " ", options: .regularExpression)
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)

        let onlyMarkers = text.replacingOccurrences(
            of: #"^(\s*(\([^)]*\)|\*[^*]*\*)\s*)+$"#,
            with: "",
            options: .regularExpression
        )
        return onlyMarkers.isEmpty ? "" : text
    }
}
