import Foundation

/// One exported action: a JSON text file with a marker saying what it is. It holds
/// settings only, nothing that could run.
struct QuickActionFile: Codable, Equatable, Sendable {
    static let formatName = "voxxloop-quick-action"
    static let currentVersion = 1

    var format = QuickActionFile.formatName
    var version = QuickActionFile.currentVersion
    var action: QuickAction

    init(action: QuickAction) {
        self.action = action
    }

    func data() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    /// Reads an exported action. Throws `QuickActionFileError` for anything else.
    static func read(_ data: Data) throws -> QuickActionFile {
        guard let file = try? JSONDecoder().decode(QuickActionFile.self, from: data), file.format == formatName
        else { throw QuickActionFileError.notAnAction }
        guard file.version <= currentVersion else { throw QuickActionFileError.newerVersion }
        return file
    }
}
