/// A JSON-RPC error of the Model Context Protocol.
struct MCPError: Error, Equatable {
    var code: Int
    var message: String
    var data: JSONValue?

    static let parseError = MCPError(code: -32700, message: "Parse error")
    static let invalidRequest = MCPError(code: -32600, message: "Invalid request")

    static func methodNotFound(_ method: String) -> MCPError {
        MCPError(code: -32601, message: "Method not found: \(method)")
    }

    static func invalidParams(_ message: String) -> MCPError {
        MCPError(code: -32602, message: message)
    }

    static func unsupportedVersion(_ requested: String, supported: [String]) -> MCPError {
        MCPError(
            code: -32022, message: "Unsupported protocol version",
            data: ["supported": .array(supported.map(JSONValue.string)), "requested": .string(requested)])
    }
}
