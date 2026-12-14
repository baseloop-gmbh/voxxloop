/// The user's quick actions as they are saved: the actions in the order of the settings,
/// and which of them the quick action key runs when it is pressed and released.
struct QuickActionList: Codable, Equatable, Sendable {
    var defaultID: QuickAction.ID?
    var actions: [QuickAction]

    private enum CodingKeys: String, CodingKey {
        case defaultID = "default"
        case actions
    }
}
