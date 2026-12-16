import Foundation

@testable import Voxxloop

extension ClaudeModelStore {
    /// What the Models API answers, shortened to three models with different abilities.
    nonisolated static let sampleReply = Data(
        """
        {"data": [
          {"type": "model", "id": "claude-sonnet-5-5", "display_name": "Claude Sonnet 5.5", "lifecycle": "active",
           "line": "sonnet", "capabilities": {
            "effort": {"supported": true, "low": {"supported": true}, "medium": {"supported": true}, "xhigh": null},
            "thinking": {"supported": true, "types": {
              "disabled": {"supported": false}, "between_tools": {"supported": true}}}}},
          {"type": "model", "id": "claude-opus-5-5", "display_name": "Claude Opus 5.5", "lifecycle": "active",
           "capabilities": {
            "effort": {"supported": true, "low": {"supported": true}, "medium": {"supported": true}},
            "thinking": {"supported": true, "types": {
              "disabled": {"supported": false}, "between_tools": {"supported": false}}}}},
          {"type": "model", "id": "claude-haiku-5-5", "display_name": "Claude Haiku 5.5", "lifecycle": "active",
           "capabilities": null},
          {"type": "model", "id": "claude-haiku-4-5-20251001", "display_name": "Claude Haiku 4.5",
           "lifecycle": "deprecated", "capabilities": {
            "effort": {"supported": false, "low": {"supported": false}, "medium": {"supported": false}},
            "thinking": {"supported": true, "types": {
              "disabled": {"supported": true}, "between_tools": {"supported": false}}}}}
        ], "has_more": false, "first_id": "claude-sonnet-5-5", "last_id": "claude-haiku-4-5-20251001"}
        """.utf8)

    nonisolated static func reply(_ data: Data, status: Int = 200, to request: URLRequest) throws -> (
        Data, URLResponse
    ) {
        guard let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
        else { throw URLError(.badURL) }
        return (data, response)
    }

    /// A store that loads the sample without a network.
    static func sample() -> ClaudeModelStore {
        let defaults = UserDefaults(suiteName: "ClaudeModelStore.sample") ?? .standard
        defaults.removePersistentDomain(forName: "ClaudeModelStore.sample")
        return ClaudeModelStore(
            keyStore: FakeAPIKeyStore(key: "sk-ant-test"), settings: CleanupSettings(defaults: defaults),
            defaults: defaults, fetch: { try reply(sampleReply, to: $0) })
    }
}
