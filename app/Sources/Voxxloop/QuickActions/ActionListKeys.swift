/// The keyboard while the list of actions is open. The real one takes the list's keys
/// from the frontmost app for that time and watches the modifiers of the quick action
/// key; tests use a fake.
@MainActor
protocol ActionListKeys: AnyObject {
    /// Starts reporting keys until `stop()`. Returns `false` if the list should not
    /// open at all: the modifiers of the quick action key are up again already, or the
    /// keyboard cannot be watched. The default action then runs at once.
    func start(onKey: @escaping @MainActor (ActionListKey) -> Void) -> Bool

    /// Gives the keys back to the frontmost app.
    func stop()
}
