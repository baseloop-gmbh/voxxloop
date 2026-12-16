import Foundation

/// The reply of the Models API (`GET /v1/models`), as far as voxxloop uses it.
struct ClaudeModelPage: Decodable {
    private struct Support: Decodable {
        let supported: Bool
    }

    private struct Effort: Decodable {
        let low: Support?
        let medium: Support?
    }

    private struct Thinking: Decodable {
        struct Types: Decodable {
            let disabled: Support?
            let betweenTools: Support?

            enum CodingKeys: String, CodingKey {
                case disabled
                case betweenTools = "between_tools"
            }
        }

        let types: Types
    }

    private struct Capabilities: Decodable {
        let effort: Effort
        let thinking: Thinking
    }

    private struct Entry: Decodable {
        let id: String
        let displayName: String
        let lifecycle: String?
        let capabilities: Capabilities?

        enum CodingKeys: String, CodingKey {
            case id, lifecycle, capabilities
            case displayName = "display_name"
        }
    }

    /// Newest first, as the API lists them.
    let models: [ClaudeModel]

    private enum CodingKeys: String, CodingKey {
        case data
    }

    init(from decoder: any Decoder) throws {
        let entries = try decoder.container(keyedBy: CodingKeys.self).decode([Entry].self, forKey: .data)
        models = entries.map { entry in
            ClaudeModel(
                id: entry.id, name: entry.displayName, isDeprecated: entry.lifecycle == "deprecated",
                capabilities: entry.capabilities.map(Self.capabilities))
        }
    }

    /// Only the levels voxxloop sends are looked at.
    private static func capabilities(_ listed: Capabilities) -> ClaudeModel.Capabilities {
        var efforts: Set<String> = []
        if listed.effort.low?.supported == true { efforts.insert("low") }
        if listed.effort.medium?.supported == true { efforts.insert("medium") }
        let types = listed.thinking.types
        let off: String? =
            if types.disabled?.supported == true {
                "disabled"
            } else if types.betweenTools?.supported == true {
                "between_tools"
            } else {
                nil
            }
        return .init(efforts: efforts, thinkingOff: off)
    }
}
