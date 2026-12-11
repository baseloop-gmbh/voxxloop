/// Whether dictation can be started with the Fn/Globe key.
enum FnKeyStatus: Equatable, Sendable {
    case off
    case active
    /// macOS refused the event tap; Input Monitoring has to be allowed.
    case needsPermission
}
