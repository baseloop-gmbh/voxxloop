/// A named profile for how dictated text is handled (SPEC section 4). The user can edit
/// the built-in modes and add their own; `ModeStore` keeps them.
struct Mode: Codable, Equatable, Hashable, Sendable, Identifiable {
    /// The id of the mode used for every app without a mode of its own.
    static let defaultID = "default"

    var id: String
    var name: String
    /// Apps this mode applies to. Each app belongs to at most one mode.
    var bundleIDs: [String]
    /// Websites this mode applies to in a browser, by host name. Each belongs to at most
    /// one mode and wins over the browser's own mode.
    var websites: [String] = []
    var insertion: InsertionMethod
    /// Whether the transcript is cleaned up.
    var polish: Bool
    /// Where this mode is cleaned up (SPEC section 5, Backends); `nil` for the backend
    /// in the Cleanup settings. Changing it changes nothing else about the mode.
    var cleanupBackend: CleanupBackend?
    /// How to clean up, added to the fixed rules.
    var instructions: String
    var contextUse: ContextUse
    /// How the user writes in these apps, in their own words (SPEC section 4,
    /// Personal style).
    var style = ""
    /// A text the user wrote in that style, for tone and form only.
    var example = ""
    /// The Claude model that cleans up in this mode; empty for the one in the Cleanup
    /// settings.
    var cleanupModel = ""
    /// How many seconds cleanup may take in this mode before the transcript is inserted as
    /// it is; `nil` for the usual time.
    var cleanupTimeout: Int?
    /// The model for writing in this mode (SPEC section 4, Writing model); empty for the
    /// one in the Cleanup settings.
    var writingModel = ""
    /// The language Claude writes the text in: a language code, or `sameAsInput` for the
    /// language that was spoken.
    var outputLanguage = Mode.sameAsInput

    /// The choices for `cleanupTimeout`.
    static let timeouts = [6, 8, 10, 15, 20, 30]

    static let sameAsInput = "same-as-input"

    /// The code of the output language, if the mode names one.
    var outputLanguageCode: String? {
        outputLanguage == Self.sameAsInput || outputLanguage.isEmpty ? nil : outputLanguage
    }

    var isDefault: Bool { id == Self.defaultID }

    /// Everything else.
    static let standard = Mode(
        id: defaultID,
        name: String(localized: "Default"),
        bundleIDs: [],
        insertion: .paste,
        polish: true,
        instructions: """
            Remove filler words (such as um, uh, äh, ähm), false starts, stutters and accidental \
            repetitions. Fix punctuation, capitalisation and obvious recognition errors. Keep the \
            wording, tone and meaning; do not rephrase, summarise or shorten beyond that.
            """,
        contextUse: .instruction
    )

    /// Terminals and coding agents in them: text is typed, so it can be read before
    /// pressing Enter.
    static let terminal = Mode(
        id: "terminal",
        name: String(localized: "Terminal"),
        bundleIDs: [
            "com.mitchellh.ghostty",
            "com.superlogical.rex",
            "com.apple.Terminal",
            "com.googlecode.iterm2",
        ],
        insertion: .type,
        // Fast and local: the speech model's punctuation is enough at a prompt.
        polish: false,
        instructions: "",
        contextUse: .reference
    )

    /// Prompts for coding agents outside the terminal.
    static let agentPrompt = Mode(
        id: "agent-prompt",
        name: String(localized: "Agents & IDEs"),
        bundleIDs: [
            "com.microsoft.VSCode",
            "com.todesktop.230313mzl4w4u92",  // Cursor
            "com.anthropic.claudefordesktop",
        ],
        websites: ["claude.ai", "langdock.com"],
        insertion: .paste,
        polish: true,
        instructions: """
            Remove filler words and false starts. Clean up into a clear instruction for a coding \
            agent. Keep code identifiers, file paths, commands and English technical terms exactly \
            as spoken. No greeting, no sign-off.
            """,
        // The agent should do the work, not the cleanup model.
        contextUse: .reference
    )

    static let message = Mode(
        id: "message",
        name: String(localized: "Message"),
        bundleIDs: [
            "com.microsoft.teams2",
            "com.tinyspeck.slackmacgap",
            "net.whatsapp.WhatsApp",
            "com.apple.MobileSMS",
            "org.whispersystems.signal-desktop",
        ],
        websites: ["teams.microsoft.com", "teams.live.com", "app.slack.com", "web.whatsapp.com"],
        insertion: .paste,
        polish: true,
        instructions: """
            Remove filler words and false starts and fix punctuation. Keep it short and \
            conversational, like a chat message. No formal structure, and no greeting or sign-off \
            unless it was spoken.
            """,
        contextUse: .instruction
    )

    static let email = Mode(
        id: "email",
        name: String(localized: "Email"),
        bundleIDs: ["com.microsoft.Outlook", "com.apple.mail"],
        websites: ["outlook.office.com", "outlook.office365.com", "outlook.live.com", "mail.google.com"],
        insertion: .paste,
        polish: true,
        instructions: """
            Remove filler words and false starts. Write full sentences with correct punctuation, \
            and start a new paragraph where the topic changes. Use a polite, professional register. \
            Do not add a greeting, a closing or a signature that was not spoken.
            """,
        contextUse: .instruction
    )

    /// The transcript exactly as recognised.
    static let raw = Mode(
        id: "raw",
        name: String(localized: "Raw"),
        bundleIDs: [],
        insertion: .paste,
        polish: false,
        instructions: "",
        contextUse: .reference
    )

    /// Whether the user described a personal style for this mode.
    var hasStyle: Bool {
        !style.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !example.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The modes a new user starts with, in the order the settings list them.
    static let builtIn: [Mode] = [.standard, .terminal, .agentPrompt, .message, .email, .raw]
}

extension Mode {
    private enum CodingKeys: String, CodingKey {
        case id, name, bundleIDs, websites, insertion, polish, instructions, contextUse, style, example, writingModel
        case outputLanguage, cleanupBackend, cleanupModel, cleanupTimeout
    }

    /// Fields added after the first release are optional, so modes saved by an older
    /// version still load instead of falling back to the built-in modes.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(String.self, forKey: .id)
        self.id = id
        name = try container.decode(String.self, forKey: .name)
        bundleIDs = try container.decodeIfPresent([String].self, forKey: .bundleIDs) ?? []
        // Saved before websites existed: a built-in mode gets its websites once.
        websites =
            try container.decodeIfPresent([String].self, forKey: .websites)
            ?? Mode.builtIn.first { $0.id == id }?.websites ?? []
        insertion = try container.decodeIfPresent(InsertionMethod.self, forKey: .insertion) ?? .paste
        polish = try container.decodeIfPresent(Bool.self, forKey: .polish) ?? true
        instructions = try container.decodeIfPresent(String.self, forKey: .instructions) ?? ""
        contextUse = try container.decodeIfPresent(ContextUse.self, forKey: .contextUse) ?? .reference
        style = try container.decodeIfPresent(String.self, forKey: .style) ?? ""
        example = try container.decodeIfPresent(String.self, forKey: .example) ?? ""
        writingModel = try container.decodeIfPresent(String.self, forKey: .writingModel) ?? ""
        cleanupModel = try container.decodeIfPresent(String.self, forKey: .cleanupModel) ?? ""
        cleanupTimeout = try container.decodeIfPresent(Int.self, forKey: .cleanupTimeout)
            .flatMap { Mode.timeouts.contains($0) ? $0 : nil }
        outputLanguage = try container.decodeIfPresent(String.self, forKey: .outputLanguage) ?? Mode.sameAsInput
        // A backend this version does not know is the backend from the settings.
        cleanupBackend = (try? container.decodeIfPresent(String.self, forKey: .cleanupBackend))
            .flatMap { $0 }.flatMap(CleanupBackend.init(rawValue:))
    }
}
