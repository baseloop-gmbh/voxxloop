import Foundation

/// Writes a term from the vocabulary where the speech model heard something close to
/// it: "Worktories" becomes "Worktrees" (SPEC section 4, Vocabulary). No small model
/// does this by itself, so it happens here, before the model, and only where the match
/// is clear. Everything else is left as it was said.
enum VocabularyCorrector {
    /// How alike a word and a term have to be.
    static let minimumSimilarity = 0.8
    /// Shorter words and terms are only ever common words.
    static let minimumLength = 4

    /// - Parameter isKnownWord: Whether a word is in the dictionary. Such a word is what
    ///   was said and not a misheard term: "extra" is not "Entra".
    static func correct(_ text: String, hints: [String], isKnownWord: (String) -> Bool) -> String {
        let terms = hints.compactMap(Term.init)
        guard !terms.isEmpty else { return text }

        let words = text.matches(of: /[\p{L}\p{N}]+/).map(\.range)
        var result = ""
        var position = text.startIndex
        var index = 0
        while index < words.count {
            let single = words[index]
            var replaced: (range: Range<String.Index>, term: String, count: Int)?
            // Two words first: "git hub" is GitHub, not "git" and "hub".
            if index + 1 < words.count {
                let next = words[index + 1]
                let between = text[single.upperBound..<next.lowerBound]
                if between.allSatisfy(\.isWhitespace),
                    let term = match([String(text[single]), String(text[next])], in: terms, isKnownWord: isKnownWord)
                {
                    replaced = (single.lowerBound..<next.upperBound, term, 2)
                }
            }
            if replaced == nil, let term = match([String(text[single])], in: terms, isKnownWord: isKnownWord) {
                replaced = (single, term, 1)
            }
            if let replaced {
                result += text[position..<replaced.range.lowerBound]
                result += replaced.term
                position = replaced.range.upperBound
                index += replaced.count
            } else {
                index += 1
            }
        }
        result += text[position...]
        return result
    }

    /// The term these words stand for, if exactly one term fits clearly.
    private static func match(_ words: [String], in terms: [Term], isKnownWord: (String) -> Bool) -> String? {
        let spoken = words.joined().lowercased()
        guard spoken.count >= minimumLength else { return nil }

        // Said right, written differently: "github", "git hub".
        let same = terms.filter { $0.compact == spoken }
        if !same.isEmpty {
            return same.count == 1 ? same[0].written : nil
        }
        // Two words that are both real words were most likely meant as they are.
        guard !words.allSatisfy(isKnownWord) else { return nil }

        var best: (term: Term, similarity: Double)?
        var isTied = false
        for term in terms {
            // One is the other with an ending: an inflected form such as "Worktree"
            // for "Worktrees" stays as it was said.
            guard !term.compact.hasPrefix(spoken), !spoken.hasPrefix(term.compact) else { continue }
            let similarity = TextSimilarity.ratio(spoken, term.compact)
            guard similarity >= minimumSimilarity else { continue }
            // One of two words is the term already, or closer to it than both together:
            // "a GitHub" is not GitHub.
            guard
                words.count == 1
                    || words.allSatisfy({ TextSimilarity.ratio($0.lowercased(), term.compact) < similarity })
            else { continue }
            if let current = best, similarity <= current.similarity {
                isTied = isTied || similarity == current.similarity
            } else {
                best = (term, similarity)
                isTied = false
            }
        }
        return isTied ? nil : best?.term.written
    }

    private struct Term {
        /// As the user wrote it.
        let written: String
        /// Lowercased letters and digits only, so "Claude Code" equals "claudecode".
        let compact: String

        init?(_ hint: String) {
            written = hint.trimmingCharacters(in: .whitespaces)
            compact = String(written.lowercased().unicodeScalars.filter(CharacterSet.alphanumerics.contains))
            guard compact.count >= VocabularyCorrector.minimumLength else { return nil }
        }
    }
}
