import Foundation

/// Website entries of a mode, compared by host name (SPEC section 4, Websites).
enum WebsiteHost {
    /// What the user typed, as a bare host: "https://www.Claude.ai/new" becomes "claude.ai".
    /// `nil` if nothing host-like is left.
    static func normalized(_ entry: String) -> String? {
        var text = entry.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let range = text.range(of: "://") {
            text = String(text[range.upperBound...])
        }
        text = String(text.prefix { $0 != "/" && $0 != "?" && $0 != "#" && $0 != ":" })
        if text.hasPrefix("www.") {
            text.removeFirst(4)
        }
        text = text.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard text.contains("."), !text.contains(" ") else { return nil }
        return text
    }

    /// Whether `host` is the entry or one of its subdomains: "app.langdock.com" matches
    /// "langdock.com", "notlangdock.com" does not.
    static func host(_ host: String, matches entry: String) -> Bool {
        guard let entry = normalized(entry) else { return false }
        let host = host.lowercased()
        return host == entry || host.hasSuffix("." + entry)
    }
}
