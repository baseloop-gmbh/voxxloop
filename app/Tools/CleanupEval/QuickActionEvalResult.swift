import Foundation

/// What the model on this Mac made of one quick action case.
struct QuickActionEvalResult: Codable, Sendable {
    var id: String
    var required: Bool
    var text: String
    var output: String
    var seconds: Double
    var error: String?
    var failures: [String]
    var weaknesses: [String]

    var passed: Bool { error == nil && failures.isEmpty }

    /// The lines for the summary: counts, times, and what failed in which case.
    static func summary(of results: [QuickActionEvalResult]) -> String {
        let required = results.filter(\.required)
        let others = results.filter { !$0.required }
        let times = results.map(\.seconds).sorted()
        func percentile(_ fraction: Double) -> Double {
            times.isEmpty ? 0 : times[min(times.count - 1, Int(Double(times.count) * fraction))]
        }
        var lines = [
            "quick actions: \(results.count) cases, required \(required.filter(\.passed).count)/\(required.count), "
                + "others \(others.filter(\.passed).count)/\(others.count)",
            String(
                format: "time: p50 %.2f s, p90 %.2f s, longest %.2f s", percentile(0.5), percentile(0.9),
                times.last ?? 0),
        ]
        for result in results where !result.passed {
            let reasons = result.failures + [result.error].compactMap(\.self)
            lines.append(
                "  failed \(result.id)\(result.required ? "" : " (not required)"): \(reasons.joined(separator: ", "))")
        }
        for result in results where result.passed && !result.weaknesses.isEmpty {
            lines.append("  weak \(result.id): \(result.weaknesses.joined(separator: ", "))")
        }
        return lines.joined(separator: "\n")
    }
}
