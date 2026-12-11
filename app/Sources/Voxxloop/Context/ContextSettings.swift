import Foundation
import Observation

/// The two context settings (SPEC section 5): the selection is used by default, the
/// clipboard only when the user turns it on.
@MainActor
@Observable
final class ContextSettings {
    private static let selectionKey = "contextUseSelection"
    private static let clipboardKey = "contextUseClipboard"

    var useSelection: Bool {
        didSet { defaults.set(useSelection, forKey: Self.selectionKey) }
    }

    var useClipboard: Bool {
        didSet { defaults.set(useClipboard, forKey: Self.clipboardKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        useSelection = defaults.object(forKey: Self.selectionKey) as? Bool ?? true
        useClipboard = defaults.bool(forKey: Self.clipboardKey)
    }

    var options: ContextOptions {
        ContextOptions(useSelection: useSelection, useClipboard: useClipboard)
    }
}
