/// Where the Anthropic API key is kept.
protocol APIKeyStore: Sendable {
    func read() -> String?
    func save(_ key: String) throws
    func delete() throws
}
