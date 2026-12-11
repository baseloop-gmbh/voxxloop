import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Fixed default until onboarding lets the user choose (M4): Control-Option-D.
    static let toggleDictation = Self("toggleDictation", initial: .init(.d, modifiers: [.control, .option]))
}
