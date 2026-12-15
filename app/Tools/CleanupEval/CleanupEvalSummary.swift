import Foundation

/// The numbers of one run, as issue #7 states its bar.
struct CleanupEvalSummary: Sendable {
    let results: [CleanupEvalResult]

    private var history: [CleanupEvalResult] { results.filter { !$0.isEdgeCase } }
    private var edge: [CleanupEvalResult] { results.filter(\.isEdgeCase) }

    var better: Int { history.filter(\.isBetter).count }
    var worse: Int { history.filter(\.isWorse).count }
    var same: Int { history.count - better - worse }
    var muchWorse: Int { history.filter(\.isMuchWorse).count }
    var errors: Int { results.filter { $0.error != nil }.count }
    var leaks: Int { history.filter { !$0.leaked.isEmpty }.count }
    var languageFlips: Int { history.filter(\.languageFlip).count }
    var guardRejections: Int { history.filter { !$0.guardOK }.count }
    /// Judged by what is inserted, which is what was said when cleanup failed.
    var edgePassed: Int { edge.filter(\.failures.isEmpty).count }
    var edgeFailures: [String] {
        edge.filter { !$0.failures.isEmpty }.map { "\($0.id): \($0.failures.joined(separator: ", "))" }
    }

    func percentile(_ fraction: Double) -> Double {
        let times = results.map(\.seconds).sorted()
        guard !times.isEmpty else { return 0 }
        return times[min(times.count - 1, Int(Double(times.count) * fraction))]
    }

    var text: String {
        func percent(_ count: Int) -> String {
            history.isEmpty ? "-" : String(format: "%.0f %%", 100 * Double(count) / Double(history.count))
        }
        var lines = [
            "cases: \(history.count) from the history, \(edge.count) edge cases",
            "cleanup failed, inserted as said: \(errors)",
            "better / same / worse than raw: \(better) / \(same) / \(worse) (much worse: \(muchWorse))",
            "vocabulary leaks: \(percent(leaks)), language flips: \(percent(languageFlips)), "
                + "guard rejections: \(percent(guardRejections))",
            "edge cases: \(edgePassed)/\(edge.count)",
            String(format: "time: p50 %.2f s, p90 %.2f s", percentile(0.5), percentile(0.9)),
        ]
        lines += edgeFailures.map { "  failed \($0)" }
        return lines.joined(separator: "\n")
    }
}
