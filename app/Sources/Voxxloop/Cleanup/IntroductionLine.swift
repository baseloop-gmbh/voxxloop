import Foundation

/// The line a model sometimes puts above its answer although the prompt forbids it, such
/// as "Hier ist die bereinigte Fassung:" (SPEC section 5). The prompt prevents nearly all
/// of them; this takes out what is left.
enum IntroductionLine {
    /// A longer first line is more likely part of the text.
    static let maximumLength = 120

    /// Beginnings of words with which a model describes its own work. Compared without case.
    /// Words that are headings themselves, such as "Ergebnis" or "Version", are left out:
    /// in a mode that translates, "Ergebnisse:" rightly becomes "Results:".
    private static let labels = [
        "bereinigt", "aufbereit", "überarbeitet", "korrigiert", "umformuliert", "formatiert",
        "cleaned", "polished", "corrected", "revised", "rewritten", "edited", "formatted",
    ]

    /// `output` without such a line. It goes only if it stands alone above the text, ends
    /// with a colon and describes the work in words that are not in `sources`: a heading
    /// the user dictated stays.
    /// - Parameter sources: Everything the line could rightly come from: what was said,
    ///   and for a correction also the text before it.
    static func removed(from output: String, sources: [String]) -> String {
        guard let end = output.firstIndex(where: \.isNewline) else { return output }
        let line = output[..<end].trimmingCharacters(in: CharacterSet(charactersIn: " \t*_#"))
        let rest = output[end...].trimmingCharacters(in: .whitespacesAndNewlines)
        guard line.hasSuffix(":"), line.count <= maximumLength, !rest.isEmpty else { return output }

        let used = labels.filter { label in words(line).contains { $0.hasPrefix(label) } }
        guard !used.isEmpty else { return output }
        let said = Set(sources.flatMap(words))
        guard !used.contains(where: { label in said.contains { $0.hasPrefix(label) } }) else { return output }
        Log.cleanup.notice("Removed an introduction above the text")
        return rest
    }

    private static func words(_ text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
    }
}
