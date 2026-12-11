import Foundation

/// A value kept as a JSON file in Application Support. Reading a missing or damaged
/// file gives `nil`, so the caller falls back to its defaults.
struct JSONFile<Value: Codable>: Sendable {
    let url: URL

    /// A file in the app's folder in Application Support.
    static func named(_ name: String) -> JSONFile {
        JSONFile(url: URL.applicationSupportDirectory.appending(path: "voxxloop").appending(path: name))
    }

    func read() -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try JSONDecoder().decode(Value.self, from: data)
        } catch {
            Log.settings.error("Could not read \(url.lastPathComponent, privacy: .public): \(error, privacy: .public)")
            return nil
        }
    }

    func write(_ value: Value) {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(value).write(to: url, options: .atomic)
        } catch {
            Log.settings.error("Could not write \(url.lastPathComponent, privacy: .public): \(error, privacy: .public)")
        }
    }

    func delete() {
        try? FileManager.default.removeItem(at: url)
    }
}
