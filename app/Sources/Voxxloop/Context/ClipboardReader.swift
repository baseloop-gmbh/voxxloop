import AppKit

/// Reads plain text from a pasteboard, but never what password managers and clipboard
/// tools mark as concealed or transient (see http://nspasteboard.org).
enum ClipboardReader {
    static let concealedType = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")

    @MainActor
    static func text(on pasteboard: NSPasteboard) -> String? {
        let types = Set(pasteboard.types ?? [])
        guard !types.contains(concealedType), !types.contains(PasteboardSnapshot.transientType) else {
            return nil
        }
        return pasteboard.string(forType: .string)
    }
}
