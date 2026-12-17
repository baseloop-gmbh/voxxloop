extension HistoryTools {
    /// What `tools/list` answers.
    static let definitions: JSONValue = [
        definition(
            .list, title: "List dictations",
            description: """
                Lists the user's dictations in a period, oldest first, with time, mode, app, window title and \
                text. Without "from" and "to" it lists today. If the result has "next_offset", call again with \
                it as "offset" for the rest. "kept_from_agents" counts dictations in modes the user does not \
                share.
                """,
            properties: period.merging(filters) { $1 }),
        definition(
            .search, title: "Search dictations",
            description: """
                Finds the user's dictations that contain a text, newest first, in what was said, what was \
                inserted, the app and the window title. Ignores case and accents. Searches for the query as it \
                stands, so try single words and other spellings: names may be misheard.
                """,
            properties: period.merging(filters) { $1 }.merging([
                "query": ["type": "string", "description": "The text to look for."]
            ]) { $1 },
            required: ["query"]),
        definition(
            .get, title: "Read a dictation",
            description: """
                Reads one dictation with what was literally said before cleanup, how long the user spoke and in \
                which language.
                """,
            properties: ["id": ["type": "string", "description": "The \"id\" from a list or a search."]],
            required: ["id"]),
    ]

    private static let period: [String: JSONValue] = [
        "from": [
            "type": "string",
            "description": "The first day, such as 2026-01-31, or a time with time zone. In the user's time zone.",
        ],
        "to": [
            "type": "string", "description": "The last day, which is included, or a time with time zone.",
        ],
    ]

    private static let filters: [String: JSONValue] = [
        "mode": ["type": "string", "description": "Only this mode, by its name, such as Email or Terminal."],
        "app": ["type": "string", "description": "Only where the app or the window title contains this."],
        "limit": ["type": "integer", "minimum": 0, "description": "At most this many. Left out, as many as fit."],
        "offset": ["type": "integer", "minimum": 0, "description": "Skip this many."],
    ]

    private static func definition(
        _ tool: Tool, title: String, description: String, properties: [String: JSONValue], required: [String] = []
    ) -> JSONValue {
        [
            "name": .string(tool.rawValue), "title": .string(title), "description": .string(description),
            "inputSchema": [
                "type": "object", "properties": .object(properties),
                "required": .array(required.map(JSONValue.string)), "additionalProperties": false,
            ],
            "annotations": ["readOnlyHint": true, "openWorldHint": false],
        ]
    }
}
