import CryptoKit
import Foundation

/// Downloads one file of the cleanup model: in pieces, so that an interrupted download
/// goes on where it stopped, and checked against its SHA-256 before it counts.
final class ModelFileDownload: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let url: URL
    private let destination: URL
    private let expected: CleanupModelManifest.File
    private let session: URLSession
    private let onBytes: @Sendable (Int64) -> Void

    // Touched only on the session's delegate queue, one callback at a time.
    private var handle: FileHandle?
    private var written: Int64 = 0
    private var failure: CleanupModelError?
    private var continuation: CheckedContinuation<Void, any Error>?

    private var partURL: URL { destination.appendingPathExtension("part") }

    /// - Parameter onBytes: Called with the bytes that are on disk so far, also with
    ///   those of an earlier attempt.
    init(
        from url: URL, to destination: URL, expecting expected: CleanupModelManifest.File, session: URLSession,
        onBytes: @escaping @Sendable (Int64) -> Void
    ) {
        self.url = url
        self.destination = destination
        self.expected = expected
        self.session = session
        self.onBytes = onBytes
    }

    /// Returns when the file is in place and verified. A file that is there already and
    /// has the right content is kept.
    func run() async throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: destination.path) {
            if try Self.matches(destination, expected) {
                onBytes(expected.bytes)
                return
            }
            try? fileManager.removeItem(at: destination)
        }

        var existing = Self.size(of: partURL)
        if existing > expected.bytes {
            try? fileManager.removeItem(at: partURL)
            existing = 0
        }
        if existing < expected.bytes {
            try await fetch(from: existing)
        }

        guard try Self.matches(partURL, expected) else {
            try? fileManager.removeItem(at: partURL)
            throw CleanupModelError.verificationFailed
        }
        do {
            try fileManager.moveItem(at: partURL, to: destination)
        } catch {
            throw CleanupModelError.storageFailed
        }
    }

    private func fetch(from offset: Int64) async throws {
        do {
            if !FileManager.default.fileExists(atPath: partURL.path) {
                FileManager.default.createFile(atPath: partURL.path, contents: nil)
            }
            let handle = try FileHandle(forWritingTo: partURL)
            try handle.seekToEnd()
            self.handle = handle
        } catch {
            throw CleanupModelError.storageFailed
        }
        defer { try? handle?.close() }
        written = offset
        onBytes(written)

        var request = URLRequest(url: url)
        if offset > 0 {
            request.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range")
        }
        let task = session.dataTask(with: request)
        task.delegate = self
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                self.continuation = continuation
                task.resume()
            }
        } onCancel: {
            task.cancel()
        }
    }

    // MARK: URLSessionDataDelegate

    func urlSession(
        _ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
        completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void
    ) {
        switch (response as? HTTPURLResponse)?.statusCode {
        case 206:
            completionHandler(.allow)
        case 200:
            // The server sent the whole file although a part was asked for: start over.
            do {
                try handle?.truncate(atOffset: 0)
                written = 0
                completionHandler(.allow)
            } catch {
                failure = .storageFailed
                completionHandler(.cancel)
            }
        default:
            failure = .downloadFailed
            completionHandler(.cancel)
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        do {
            try handle?.write(contentsOf: data)
            written += Int64(data.count)
            onBytes(written)
        } catch {
            failure = .storageFailed
            dataTask.cancel()
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        let continuation = continuation
        self.continuation = nil
        if let failure {
            continuation?.resume(throwing: failure)
        } else if let error {
            let cancelled = (error as? URLError)?.code == .cancelled
            continuation?.resume(throwing: cancelled ? CancellationError() : CleanupModelError.downloadFailed)
        } else {
            continuation?.resume()
        }
    }

    // MARK: Checking

    private static func size(of url: URL) -> Int64 {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        return (attributes?[.size] as? NSNumber)?.int64Value ?? 0
    }

    /// Whether the file has the size and the SHA-256 the manifest names.
    static func matches(_ url: URL, _ expected: CleanupModelManifest.File) throws -> Bool {
        guard size(of: url) == expected.bytes else { return false }
        return try sha256(of: url) == expected.sha256.lowercased()
    }

    static func sha256(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 4 * 1_024 * 1_024), !chunk.isEmpty {
            try Task.checkCancellation()
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
