import Foundation
import Testing

@testable import Voxxloop

struct HistoryToolsTests {
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        return calendar
    }()

    private static func time(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour)) ?? .now
    }

    private let entries = [
        HistoryEntry(text: "Offer sent.", modeID: "email", modeName: "Email", date: time(9, 23)),
        HistoryEntry(
            text: "Run the tests.", transcript: "äh run the tests", modeID: "terminal", modeName: "Terminal",
            cleanupModel: "some-model", date: time(10, 9),
            target: DictationTarget(appName: "Rex", windowTitle: "shop - Checkout"),
            recording: RecordingDetails(duration: 2.6, language: "en")),
        HistoryEntry(text: "See you at the café.", modeID: "message", modeName: "Message", date: time(10, 12)),
    ]

    private func tools(
        _ entries: [HistoryEntry]? = nil, rules: AgentAccessRules = AgentAccessRules(isEnabled: true)
    ) -> HistoryTools {
        let entries = entries ?? self.entries
        return HistoryTools(
            read: { entries }, rules: { rules }, now: { Self.time(10, 15) }, calendar: Self.calendar)
    }

    private func texts(_ result: JSONValue) -> [String] {
        guard case .array(let items) = result["dictations"] else { return [] }
        return items.compactMap { $0["text"]?.string }
    }

    @Test func nothingIsReadWhileAccessIsOff() {
        for tool in HistoryTools.Tool.allCases {
            #expect(throws: HistoryToolError.accessOff) {
                try tools(rules: AgentAccessRules()).call(tool, arguments: ["query": "tests"])
            }
        }
    }

    @Test func aListWithoutAPeriodIsToday() throws {
        let result = try tools().call(.list, arguments: [:])
        #expect(texts(result) == ["Run the tests.", "See you at the café."])
        #expect(result["total"] == 2)
        #expect(result["now"] == "2026-03-10T15:00:00+01:00")
    }

    @Test func theLastDayIsIncluded() throws {
        let result = try tools().call(.list, arguments: ["from": "2026-03-09", "to": "2026-03-09"])
        #expect(texts(result) == ["Offer sent."])
        let hours = try tools().call(
            .list, arguments: ["from": "2026-03-10T08:00:00+01:00", "to": "2026-03-10T10:00:00Z"])
        #expect(texts(hours) == ["Run the tests."])
    }

    @Test(arguments: ["yesterday", "2026-13-01", "2026-02-30", "10.03.2026"])
    func aWrongDateIsSaid(_ date: String) {
        #expect(throws: HistoryToolError.invalidDate(argument: "from")) {
            try tools().call(.list, arguments: ["from": .string(date)])
        }
    }

    @Test func anEntrySaysWhereItWent() throws {
        let result = try tools().call(.list, arguments: ["app": "checkout"])
        guard case .array(let items) = result["dictations"], let item = items.first else {
            Issue.record("No entry")
            return
        }
        #expect(item["time"] == "2026-03-10T09:00:00+01:00")
        #expect(item["app"] == "Rex")
        #expect(item["window"] == "shop - Checkout")
        #expect(item["mode"] == "Terminal")
        // What was literally said is only in the single entry.
        #expect(item["spoken"] == nil)
    }

    @Test func searchCoversTextWhatWasSaidAndTheWindowNewestFirst() throws {
        #expect(texts(try tools().call(.search, arguments: ["query": "CAFE"])) == ["See you at the café."])
        #expect(texts(try tools().call(.search, arguments: ["query": "äh run"])) == ["Run the tests."])
        #expect(texts(try tools().call(.search, arguments: ["query": "shop"])) == ["Run the tests."])
        #expect(
            texts(try tools().call(.search, arguments: ["query": "e"]))
                == ["See you at the café.", "Run the tests.", "Offer sent."])
        #expect(throws: HistoryToolError.missingArgument("query")) { try tools().call(.search, arguments: [:]) }
    }

    @Test func aHiddenModeIsOnlyCounted() throws {
        let tools = tools(rules: AgentAccessRules(isEnabled: true, hiddenModeIDs: ["message"]))
        let result = try tools.call(.list, arguments: [:])
        #expect(texts(result) == ["Run the tests."])
        #expect(result["kept_from_agents"] == 1)
        #expect(throws: HistoryToolError.notFound) {
            try tools.call(.get, arguments: ["id": .string(entries[2].id.uuidString)])
        }
    }

    @Test func aSingleEntryHasItsDetails() throws {
        let result = try tools().call(.get, arguments: ["id": .string(entries[1].id.uuidString.lowercased())])
        #expect(result["spoken"] == "äh run the tests")
        #expect(result["cleaned_up_by"] == "some-model")
        #expect(result["seconds_spoken"] == 3)
        #expect(result["language"] == "en")
    }

    @Test func aLongListComesInPages() throws {
        let many = (0..<100).map { number in
            HistoryEntry(
                text: "\(number) " + String(repeating: "x", count: 1_000),
                date: Self.time(10, 8).addingTimeInterval(Double(number)))
        }
        let tools = tools(many)
        var seen: [String] = []
        var offset = 0
        for _ in 0..<10 {
            let result = try tools.call(.list, arguments: ["offset": .integer(offset)])
            #expect(result.text.count < 50_000)
            seen += texts(result)
            guard case .integer(let next) = result["next_offset"] else { break }
            offset = next
        }
        #expect(seen == many.map(\.text))
        #expect(texts(try tools.call(.list, arguments: ["limit": 2])).count == 2)
        #expect(throws: HistoryToolError.invalidNumber(argument: "limit")) {
            try tools.call(.list, arguments: ["limit": -1])
        }
    }
}
