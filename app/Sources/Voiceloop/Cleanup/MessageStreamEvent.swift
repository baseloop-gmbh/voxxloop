/// One server-sent event of a streamed Messages API response, reduced to the fields
/// cleanup needs.
struct MessageStreamEvent: Decodable, Sendable {
    struct Delta: Decodable, Sendable {
        let type: String?
        let text: String?
        let stopReason: String?

        enum CodingKeys: String, CodingKey {
            case type, text
            case stopReason = "stop_reason"
        }
    }

    struct ErrorBody: Decodable, Sendable {
        let type: String
    }

    let type: String
    let delta: Delta?
    let error: ErrorBody?
}
