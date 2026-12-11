import Foundation

/// Collects the text of a streamed Messages API response from its `data:` lines.
struct MessageStreamParser {
    private(set) var text = ""
    private(set) var stopReason: String?
    private(set) var errorType: String?
    private(set) var isFinished = false
    /// Whether any text has arrived, for timing the first token.
    var hasText: Bool { !text.isEmpty }

    private let decoder = JSONDecoder()

    /// Feeds one line of the event stream. Lines other than `data:` are ignored.
    mutating func consume(line: String) {
        guard line.hasPrefix("data:") else { return }
        let payload = line.dropFirst("data:".count).trimmingCharacters(in: .whitespaces)
        guard let data = payload.data(using: .utf8),
            let event = try? decoder.decode(MessageStreamEvent.self, from: data)
        else { return }

        switch event.type {
        case "content_block_delta":
            // Only text; thinking deltas, if any, are skipped.
            if event.delta?.type == "text_delta", let piece = event.delta?.text {
                text += piece
            }
        case "message_delta":
            if let reason = event.delta?.stopReason {
                stopReason = reason
            }
        case "message_stop":
            isFinished = true
        case "error":
            errorType = event.error?.type ?? "error"
            isFinished = true
        default:
            break
        }
    }
}
