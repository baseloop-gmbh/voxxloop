/// Which sources a dictation may read context from (the two settings in SPEC section 5).
struct ContextOptions: Equatable, Sendable {
    static let off = ContextOptions(useSelection: false, useClipboard: false)

    var useSelection: Bool
    var useClipboard: Bool

    var isOff: Bool { !useSelection && !useClipboard }
}
