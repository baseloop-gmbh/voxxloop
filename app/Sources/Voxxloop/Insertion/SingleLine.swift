/// Text for a terminal prompt: line breaks and tabs become spaces. Typed or pasted into
/// a terminal, a line break would submit the prompt or run a command, and a tab would
/// trigger completion.
enum SingleLine {
    static func make(_ text: String) -> String {
        String(text.map { $0.isNewline || $0 == "\t" ? " " : $0 })
    }
}
