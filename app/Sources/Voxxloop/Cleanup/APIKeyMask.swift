/// Shows an API key without revealing it: the prefix and the last four characters.
enum APIKeyMask {
    static func mask(_ key: String) -> String {
        let prefix = key.hasPrefix("sk-ant-") ? "sk-ant-" : ""
        guard key.count > prefix.count + 4 else { return String(repeating: "•", count: 8) }
        return prefix + "…" + key.suffix(4)
    }
}
