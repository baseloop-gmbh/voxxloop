/// What the Accessibility API says about the selection in the focused element.
enum SelectedText: Equatable {
    /// The selected text; empty if nothing is selected.
    case text(String)
    /// The app does not tell: no focused element, or no selected-text attribute.
    case unknown
    /// The element reports no selection but is not a text field, so that says little:
    /// a web page, for example, reports none although text on it is selected.
    case notReported
}
