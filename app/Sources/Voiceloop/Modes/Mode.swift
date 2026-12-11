/// A named profile for how dictated text is handled. Only the built-in modes exist so
/// far; M4 makes them editable and adds cleanup instructions.
struct Mode: Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let bundleIDs: Set<String>
    let insertion: InsertionMethod

    /// Terminals and coding agents in them: text is typed, so it can be read before
    /// pressing Enter.
    static let terminal = Mode(
        id: "terminal",
        name: String(localized: "Terminal"),
        bundleIDs: [
            "com.mitchellh.ghostty",
            "com.superlogical.rex",
            "com.apple.Terminal",
            "com.googlecode.iterm2",
        ],
        insertion: .type
    )

    /// Everything else.
    static let standard = Mode(id: "default", name: String(localized: "Default"), bundleIDs: [], insertion: .paste)

    static let builtIn: [Mode] = [.terminal]
}
