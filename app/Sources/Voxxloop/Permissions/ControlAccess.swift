/// How far voxxloop may control other apps: insert text, read the selection. Since macOS
/// 27.3 the user can allow it for chosen apps instead of for the whole Mac.
enum ControlAccess: Equatable, Sendable {
    case notAllowed
    /// Only for apps the user added, possibly with a question before each use.
    case chosenApps
    case allApps
}
