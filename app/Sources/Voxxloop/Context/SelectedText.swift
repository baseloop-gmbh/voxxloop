/// What the Accessibility API says about the selection in the focused element.
enum SelectedText: Equatable {
    /// The selected text; empty if nothing is selected.
    case text(String)
    /// The app does not tell: no focused element, or no selected-text attribute.
    case unknown
}
