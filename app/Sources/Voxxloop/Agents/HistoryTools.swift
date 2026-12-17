import Foundation

/// The tools agents get: list, search and read the kept dictations. They change nothing.
struct HistoryTools {
    enum Tool: String, CaseIterable {
        case list = "list_dictations"
        case search = "search_dictations"
        case get = "get_dictation"
    }

    /// Claude Code puts a result of more than 50,000 characters into a file; the rest of a
    /// long list is for the next call.
    static let maximumLength = 40_000

    /// Every kept dictation, oldest first.
    let read: () -> [HistoryEntry]
    let rules: () -> AgentAccessRules
    var now: () -> Date = { .now }
    var calendar = Calendar.current

    func call(_ tool: Tool, arguments: JSONValue) throws(HistoryToolError) -> JSONValue {
        let rules = rules()
        guard rules.isEnabled else { throw .accessOff }
        switch tool {
        case .list:
            return try list(arguments, rules: rules)
        case .search:
            return try search(arguments, rules: rules)
        case .get:
            guard let id = arguments["id"]?.string else { throw .missingArgument("id") }
            guard let entry = read().first(where: { $0.id.uuidString == id.uppercased() }), rules.allows(entry) else {
                throw .notFound
            }
            return details(of: entry)
        }
    }

    // MARK: Tools

    /// Today, unless the call names a time.
    private func list(_ arguments: JSONValue, rules: AgentAccessRules) throws(HistoryToolError) -> JSONValue {
        var from = try date("from", in: arguments)
        let to = try date("to", in: arguments, isEnd: true)
        if from == nil, to == nil { from = calendar.startOfDay(for: now()) }
        let found = read().filter { matches($0, from: from, to: to, arguments: arguments) }
        return try page(of: found, arguments: arguments, rules: rules)
    }

    private func search(_ arguments: JSONValue, rules: AgentAccessRules) throws(HistoryToolError) -> JSONValue {
        let query = arguments["query"]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !query.isEmpty else { throw .missingArgument("query") }
        let from = try date("from", in: arguments)
        let to = try date("to", in: arguments, isEnd: true)
        let found = read().filter { entry in
            matches(entry, from: from, to: to, arguments: arguments)
                && [entry.text, entry.transcript, entry.target?.summary].contains {
                    $0?.localizedStandardContains(query) == true
                }
        }
        return try page(of: found.reversed(), arguments: arguments, rules: rules)
    }

    private func matches(_ entry: HistoryEntry, from: Date?, to: Date?, arguments: JSONValue) -> Bool {
        if let from, entry.date < from { return false }
        if let to, entry.date >= to { return false }
        if let mode = arguments["mode"]?.string, !mode.isEmpty,
            entry.modeName?.localizedCaseInsensitiveCompare(mode) != .orderedSame
        {
            return false
        }
        if let app = arguments["app"]?.string, !app.isEmpty,
            entry.target?.summary?.localizedStandardContains(app) != true
        {
            return false
        }
        return true
    }

    /// The entries from `offset` on, as many as fit.
    private func page(of found: [HistoryEntry], arguments: JSONValue, rules: AgentAccessRules)
        throws(HistoryToolError) -> JSONValue
    {
        let offset = try number("offset", in: arguments) ?? 0
        let limit = try number("limit", in: arguments) ?? .max
        let allowed = found.filter(rules.allows)
        var listed: [JSONValue] = []
        var length = 0
        for entry in allowed.dropFirst(offset).prefix(limit) {
            let value = summary(of: entry)
            length += value.text.count
            if length > Self.maximumLength, !listed.isEmpty { break }
            listed.append(value)
        }
        var result: [String: JSONValue] = [
            "now": .string(format(now())), "total": .integer(allowed.count), "dictations": .array(listed),
        ]
        let next = offset + listed.count
        if next < allowed.count { result["next_offset"] = .integer(next) }
        if allowed.count < found.count {
            result["kept_from_agents"] = .integer(found.count - allowed.count)
        }
        return .object(result)
    }

    // MARK: Entries

    private func summary(of entry: HistoryEntry) -> JSONValue {
        .object(fields(of: entry))
    }

    private func fields(of entry: HistoryEntry) -> [String: JSONValue] {
        var fields: [String: JSONValue] = [
            "id": .string(entry.id.uuidString), "time": .string(format(entry.date)), "text": .string(entry.text),
        ]
        fields["mode"] = entry.modeName.map(JSONValue.string)
        fields["app"] = (entry.target?.appName ?? entry.target?.bundleID).map(JSONValue.string)
        fields["window"] = entry.target?.windowTitle.map(JSONValue.string)
        fields["failure"] = entry.failure.map { .string($0.rawValue) }
        return fields
    }

    private func details(of entry: HistoryEntry) -> JSONValue {
        var fields = fields(of: entry)
        fields["spoken"] = entry.transcript.map(JSONValue.string)
        fields["cleaned_up_by"] = entry.cleanupModel.map(JSONValue.string)
        fields["seconds_spoken"] = entry.recording.map { .integer(Int($0.duration.rounded())) }
        fields["language"] = entry.recording?.language.map(JSONValue.string)
        return .object(fields)
    }

    // MARK: Arguments

    /// A day means its start, and as an end the start of the next one.
    private func date(_ name: String, in arguments: JSONValue, isEnd: Bool = false) throws(HistoryToolError) -> Date? {
        guard let value = arguments[name], value != .null else { return nil }
        guard let text = value.string else { throw .invalidDate(argument: name) }
        if text.isEmpty { return nil }
        if let time = formatter.date(from: text) { return time }
        let parts = text.split(separator: "-", omittingEmptySubsequences: false).map { Int($0) }
        guard parts.count == 3, let year = parts[0], let month = parts[1], let day = parts[2] else {
            throw .invalidDate(argument: name)
        }
        let components = DateComponents(
            calendar: calendar, timeZone: calendar.timeZone, year: year, month: month, day: day)
        guard components.isValidDate, let start = components.date else { throw .invalidDate(argument: name) }
        return isEnd ? calendar.date(byAdding: .day, value: 1, to: start) : start
    }

    private func number(_ name: String, in arguments: JSONValue) throws(HistoryToolError) -> Int? {
        switch arguments[name] {
        case nil, .null: return nil
        case .integer(let value) where value >= 0: return value
        default: throw .invalidNumber(argument: name)
        }
    }

    private func format(_ date: Date) -> String {
        formatter.string(from: date)
    }

    /// "2026-12-17T11:48:02+01:00", in the user's time zone.
    private var formatter: ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = calendar.timeZone
        return formatter
    }
}
