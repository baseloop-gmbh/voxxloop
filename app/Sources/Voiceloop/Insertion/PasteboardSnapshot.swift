import AppKit

/// A copy of everything on a pasteboard, all items and all types, so it can be put back.
struct PasteboardSnapshot: Sendable, Equatable {
    /// Marks content as short-lived so clipboard managers skip it.
    /// See http://nspasteboard.org.
    static let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    let items: [[NSPasteboard.PasteboardType: Data]]

    @MainActor
    init(of pasteboard: NSPasteboard) {
        items = (pasteboard.pasteboardItems ?? []).map { item in
            var entries: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) {
                    entries[type] = data
                }
            }
            return entries
        }
    }

    /// Replaces the pasteboard's content with this snapshot.
    @MainActor
    func restore(to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        guard !items.isEmpty else { return }
        let restored = items.map { entries in
            let item = NSPasteboardItem()
            for (type, data) in entries {
                item.setData(data, forType: type)
            }
            return item
        }
        pasteboard.writeObjects(restored)
    }

    /// Puts `text` on the pasteboard, marked as transient.
    @MainActor
    static func writeTransient(_ text: String, to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        item.setData(Data(), forType: transientType)
        pasteboard.writeObjects([item])
    }
}
