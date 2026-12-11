/// Text the user had selected or copied when a dictation started, for Claude to use
/// (SPEC section 5, Context from selection and clipboard). Never logged or stored.
struct CapturedContext: Equatable, Sendable {
    /// Longer text is cut to this many characters per source.
    static let maxLength = 20_000

    static let empty = CapturedContext(selection: nil, clipboard: nil, wasShortened: false)

    var selection: String?
    var clipboard: String?
    /// Whether a source was longer than `maxLength` and was cut.
    var wasShortened: Bool

    /// Trims both sources, drops empty ones and cuts long ones. The clipboard is left out
    /// when it holds the same text as the selection.
    static func make(selection: String?, clipboard: String?) -> CapturedContext {
        var shortened = false
        func prepare(_ text: String?) -> String? {
            guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
                return nil
            }
            guard text.count > maxLength else { return text }
            shortened = true
            return String(text.prefix(maxLength))
        }
        let selection = prepare(selection)
        var clipboard = prepare(clipboard)
        if clipboard == selection {
            clipboard = nil
        }
        return CapturedContext(selection: selection, clipboard: clipboard, wasShortened: shortened)
    }

    var isEmpty: Bool { selection == nil && clipboard == nil }

    var characterCount: Int { (selection?.count ?? 0) + (clipboard?.count ?? 0) }
}
