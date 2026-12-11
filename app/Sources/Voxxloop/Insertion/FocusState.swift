/// What has keyboard focus in the frontmost app when text is about to be inserted.
enum FocusState: Equatable, Sendable {
    /// A text field, text view or editable web content.
    case textInput
    /// Something has focus, but it does not say it takes text. Terminals and some
    /// Electron apps look like this even when typing works.
    case otherElement
    /// Nothing has focus: text sent now would go nowhere.
    case nothing
    /// The app did not answer in time, or Accessibility is off.
    case unknown
}
