/// The prompt of the cleanup model as its chat template writes it for a system and a
/// user message, with thinking switched off (`enable_thinking=false`). Written here
/// because the tokenizer the app has renders no templates; it belongs to the pinned
/// model and is checked again with every new one (SPEC section 5, Cleanup on this Mac).
enum QwenChatPrompt {
    private static let start = "<|im_start|>"
    private static let end = "<|im_end|>"

    static func render(system: String, user: String) -> String {
        """
        \(start)system
        \(content(system))\(end)
        \(start)user
        \(content(user))\(end)
        \(start)assistant
        <think>

        </think>


        """
    }

    /// Trimmed as the template does, and without the markers, so that no text can end
    /// its own turn and start another.
    private static func content(_ text: String) -> String {
        var text = text
        // Until none is left: taking one marker out can join the pieces of another.
        while text.contains(start) || text.contains(end) {
            text = text.replacingOccurrences(of: start, with: "").replacingOccurrences(of: end, with: "")
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
