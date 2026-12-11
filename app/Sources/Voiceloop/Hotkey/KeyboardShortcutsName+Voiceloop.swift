import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Starts and stops dictation. Default Option-Space: two keys, and unlike
    /// Control-Space it does not collide with input source switching or IDE completion.
    /// The user can change it in Settings.
    static let dictation = Self("dictation", initial: .init(.space, modifiers: [.option]))
}
