/// A text field that an app describes only while an accessibility setting is switched on
/// for it: what has focus, the text before the cursor, and how to switch the setting off
/// again.
@MainActor
struct RevealedFocus {
    let state: FocusState
    let context: CursorContext
    let restore: @MainActor () -> Void
}
