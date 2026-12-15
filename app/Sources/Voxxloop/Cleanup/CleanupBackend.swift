/// Where a dictation is cleaned up (SPEC section 5, Backends).
enum CleanupBackend: String, Codable, CaseIterable, Sendable, Identifiable {
    /// Claude, through the Anthropic API with the user's key.
    case claude
    /// The cleanup model voxxloop downloads and runs on this Mac with MLX.
    case localMLX = "local-mlx"
    /// Apple's own model on this Mac (FoundationModels), without a download.
    case appleOnDevice = "apple-on-device"

    var id: Self { self }

    /// Whether the text stays on this Mac.
    var isLocal: Bool { self != .claude }
}

extension CleanupBackend {
    /// As the settings and the mode editor name it.
    var title: String {
        switch self {
        case .claude: String(localized: "Claude")
        case .localMLX: String(localized: "On this Mac (Qwen3.5 4B)")
        case .appleOnDevice: String(localized: "On this Mac, basic (Apple)")
        }
    }

    /// Where the text is processed, as the list of modes and the mode editor say it.
    var location: String {
        isLocal ? String(localized: "On this Mac") : String(localized: "Anthropic API")
    }

    /// A symbol for `location`.
    var locationSymbol: String { isLocal ? "desktopcomputer" : "cloud" }
}
