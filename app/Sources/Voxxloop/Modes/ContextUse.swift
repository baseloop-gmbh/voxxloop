/// What captured context (selection, clipboard) does in a mode (SPEC section 4). Used
/// from M5 on; stored with the mode already.
enum ContextUse: String, Codable, CaseIterable, Equatable, Sendable {
    /// Context only helps with names, terms and spelling.
    case reference
    /// The transcript may be an instruction about the context and is carried out.
    case instruction
}
