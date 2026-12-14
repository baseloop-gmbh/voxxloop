import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Starts and stops dictation. Default Option-Space: two keys, and unlike
    /// Control-Space it does not collide with input source switching or IDE completion.
    /// The user can change it in Settings.
    static let dictation = Self("dictation", initial: .init(.space, modifiers: [.option]))

    /// Starts a dictation whose transcript is an instruction to write a text (SPEC
    /// section 2, Writing from an instruction).
    static let write = Self("write", initial: .init(.space, modifiers: [.option, .shift]))

    /// Inserts the last dictated text again, for when it landed in the wrong place.
    static let insertLast = Self("insertLast", initial: .init(.v, modifiers: [.control, .option]))

    /// The quick action key: pressed and let go, it runs the default action on the
    /// selected text; held, it opens the list of actions (SPEC section 13). Two keys, so
    /// it is pressed with one hand.
    static let quickActions = Self("quickActions", initial: .init(.a, modifiers: [.option]))
}
