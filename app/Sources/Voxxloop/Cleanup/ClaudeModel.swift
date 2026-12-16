/// A Claude model the user's API key can use, as the Models API lists it.
struct ClaudeModel: Codable, Equatable, Sendable, Identifiable {
    /// What a request to the model may say.
    struct Capabilities: Codable, Equatable, Sendable {
        /// The effort levels it accepts; empty for a model without the setting.
        var efforts: Set<String>
        /// The `thinking.type` that switches thinking off; `nil` for a model that always
        /// thinks.
        var thinkingOff: String?
    }

    let id: String
    /// As the list names it, such as "Claude Haiku 5.5".
    let name: String
    /// Still works, but Anthropic is going to switch it off.
    var isDeprecated = false
    /// `nil` if the list does not say.
    var capabilities: Capabilities?
}
