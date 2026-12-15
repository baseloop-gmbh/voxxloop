import Foundation

/// What the conversion of the cleanup model recorded (`conversion.json`, written by
/// `Tools/ModelConversion`): where the model comes from and the size and SHA-256 of
/// every file. The copy in the app is what a download is checked against.
struct CleanupModelManifest: Decodable, Equatable, Sendable {
    struct Upstream: Decodable, Equatable, Sendable {
        let repository: String
        let revision: String
        let license: String
    }

    struct File: Decodable, Equatable, Sendable {
        let name: String
        let bytes: Int64
        let sha256: String
    }

    let upstream: Upstream
    let files: [File]

    var totalBytes: Int64 { files.reduce(0) { $0 + $1.bytes } }

    /// Names this build: the hash of its weights. A folder downloaded for another build
    /// is not taken for this one.
    var identity: String {
        files.first { $0.name.hasSuffix(".safetensors") }?.sha256 ?? ""
    }

    /// The manifest that ships with the app.
    static let bundled: CleanupModelManifest? = {
        guard let url = Bundle.main.url(forResource: "cleanup-model", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else { return nil }
        return try? JSONDecoder().decode(CleanupModelManifest.self, from: data)
    }()
}
