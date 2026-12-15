import Foundation

/// Serves files to a download in tests, without a network, and answers range requests
/// the way a file server does. Files are kept by URL, so suites do not get in each
/// other's way.
final class ModelFileStub: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var files: [URL: Data] = [:]
    nonisolated(unsafe) private static var ranges: [URL: [String]] = [:]

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ModelFileStub.self]
        return URLSession(configuration: configuration)
    }

    static func serve(_ data: Data, at url: URL) {
        lock.withLock { files[url] = data }
    }

    /// The Range headers of the requests for `url`, in order; "" for a request without one.
    static func rangesRequested(for url: URL) -> [String] {
        lock.withLock { ranges[url] ?? [] }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        let range = request.value(forHTTPHeaderField: "Range") ?? ""
        let data = Self.lock.withLock {
            Self.ranges[url, default: []].append(range)
            return Self.files[url]
        }
        guard let data else {
            respond(status: 404, body: Data(), url: url)
            return
        }
        // "bytes=123-"
        if let start = Int(range.dropFirst("bytes=".count).dropLast()), start <= data.count {
            respond(status: 206, body: data.dropFirst(start), url: url)
        } else {
            respond(status: 200, body: data, url: url)
        }
    }

    override func stopLoading() {}

    private func respond(status: Int, body: Data, url: URL) {
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body))
        client?.urlProtocolDidFinishLoading(self)
    }
}
