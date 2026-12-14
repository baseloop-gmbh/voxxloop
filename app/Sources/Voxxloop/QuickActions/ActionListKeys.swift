/// The keyboard while the list of actions is open. The real one takes the list's keys
/// from the frontmost app for that time; tests use a fake.
@MainActor
protocol ActionListKeys: AnyObject {
    /// Reports the list's keys until `stop()`.
    func start(onKey: @escaping @MainActor (ActionListKey) -> Void)

    /// Gives the keys back to the frontmost app.
    func stop()
}
