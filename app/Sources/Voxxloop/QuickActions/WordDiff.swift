/// The difference between two texts in whole words, for the Changes view of a quick
/// action and of a cleaned-up dictation.
enum WordDiff {
    struct Segment: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            case same, removed, added
        }

        let kind: Kind
        var text: String
    }

    /// Words, runs of whitespace and single punctuation marks.
    static func tokens(_ text: String) -> [Substring] {
        var tokens: [Substring] = []
        var start = text.startIndex
        var index = text.startIndex
        func kind(_ character: Character) -> Int {
            if character.isLetter || character.isNumber { return 0 }
            return character.isWhitespace ? 1 : 2
        }
        while index < text.endIndex {
            let next = text.index(after: index)
            // A punctuation mark is a token of its own; words and whitespace run on.
            if next == text.endIndex || kind(text[next]) != kind(text[index]) || kind(text[index]) == 2 {
                tokens.append(text[start..<next])
                start = next
            }
            index = next
        }
        return tokens
    }

    /// `old` and `new` as one sequence: what both share, what was removed and what was
    /// added, in reading order.
    static func segments(from old: String, to new: String) -> [Segment] {
        let oldTokens = tokens(old)
        let newTokens = tokens(new)
        var removed = Set<Int>()
        var added = Set<Int>()
        for change in newTokens.difference(from: oldTokens) {
            switch change {
            case .remove(let offset, _, _): removed.insert(offset)
            case .insert(let offset, _, _): added.insert(offset)
            }
        }
        var segments: [Segment] = []
        func append(_ kind: Segment.Kind, _ token: Substring) {
            if let last = segments.indices.last, segments[last].kind == kind {
                segments[last].text += token
            } else {
                segments.append(Segment(kind: kind, text: String(token)))
            }
        }
        var oldIndex = 0
        var newIndex = 0
        while oldIndex < oldTokens.count || newIndex < newTokens.count {
            if oldIndex < oldTokens.count, removed.contains(oldIndex) {
                append(.removed, oldTokens[oldIndex])
                oldIndex += 1
            } else if newIndex < newTokens.count, added.contains(newIndex) {
                append(.added, newTokens[newIndex])
                newIndex += 1
            } else if oldIndex < oldTokens.count, newIndex < newTokens.count {
                append(.same, newTokens[newIndex])
                oldIndex += 1
                newIndex += 1
            } else {
                break
            }
        }
        return segments
    }

    /// Below this share of common letters, two texts are shown side by side.
    static let rewriteShare = 0.35

    /// Whether the two texts have so little in common that their difference says less
    /// than the texts next to each other: a translation, or a text written anew.
    static func isRewrite(_ segments: [Segment]) -> Bool {
        func letters(_ kind: Segment.Kind) -> Int {
            segments.filter { $0.kind == kind }.reduce(0) { sum, segment in
                sum + segment.text.count { $0.isLetter || $0.isNumber }
            }
        }
        let same = letters(.same)
        let longer = same + max(letters(.removed), letters(.added))
        return longer > 0 && Double(same) / Double(longer) < rewriteShare
    }

    /// How many places differ: a word replaced by another counts once.
    static func changeCount(_ segments: [Segment]) -> Int {
        var count = 0
        var inChange = false
        for segment in segments {
            let changed = segment.kind != .same
            if changed, !inChange { count += 1 }
            inChange = changed
        }
        return count
    }
}
