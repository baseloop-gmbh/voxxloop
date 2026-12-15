import Foundation

@testable import Voxxloop

/// Judges an output without a person reading it: against what Claude wrote for the
/// same dictation, and against the checks of an edge case.
enum CleanupEvalScore {
    static func result(
        for item: CleanupEvalCase, output: String, seconds: Double, error: String?
    ) -> CleanupEvalResult {
        let guardOK = PolishGuard.accepts(output, for: item.transcript)
        var failures: [String] = []
        for text in item.mustContain where output.range(of: text, options: .caseInsensitive) == nil {
            failures.append("missing '\(text)'")
        }
        for text in item.mustNotContain where output.range(of: text, options: .caseInsensitive) != nil {
            failures.append("has '\(text)'")
        }
        if item.question, !output.contains("?") { failures.append("not a question") }
        if !guardOK { failures.append("guard") }

        return CleanupEvalResult(
            id: item.id, transcript: item.transcript, reference: item.reference, output: output, seconds: seconds,
            error: error, guardOK: guardOK,
            unchanged: output == item.transcript.trimmingCharacters(in: .whitespacesAndNewlines),
            leaked: leakedTerms(in: output, for: item), languageFlip: isLanguageFlip(output, for: item),
            outputSimilarity: item.reference.map { similarity(output, $0) },
            rawSimilarity: item.reference.map { similarity(item.transcript, $0) }, failures: failures)
    }

    /// Likeness by words, case and punctuation ignored. 1 is the same text.
    static func similarity(_ first: String, _ second: String) -> Double {
        let (a, b) = (words(first), words(second))
        let longer = max(a.count, b.count)
        return longer == 0 ? 1 : 1 - Double(distance(a, b)) / Double(longer)
    }

    private static func words(_ text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
    }

    private static func distance(_ a: [String], _ b: [String]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        var current = previous
        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            swap(&previous, &current)
        }
        return previous[b.count]
    }

    private static func leakedTerms(in output: String, for item: CleanupEvalCase) -> [String] {
        let said = (item.transcript + " " + (item.reference ?? "")).lowercased()
        return item.vocabulary.filter { term in
            output.range(of: term, options: .caseInsensitive) != nil && !said.contains(term.lowercased())
        }
    }

    /// German in, English out, or the other way round, unless Claude did the same.
    private static func isLanguageFlip(_ output: String, for item: CleanupEvalCase) -> Bool {
        guard let spoken = language(of: item.transcript), let written = language(of: output), spoken != written
        else { return false }
        let reference = item.reference.flatMap(language)
        return reference == nil || reference == spoken
    }

    private static func language(of text: String) -> String? {
        guard text.count >= TranscriptLanguage.minimumLength,
            let best = LanguageDetector.mostLikely(of: text, among: Language.allCases.map(\.rawValue)),
            best.confidence >= TranscriptLanguage.minimumConfidence
        else { return nil }
        return best.code
    }
}
