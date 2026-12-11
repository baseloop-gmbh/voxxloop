import Foundation

/// Applies replacements to a transcript: whole words only, matched without regard to
/// case, written exactly as given. Longer spoken forms win over shorter ones.
enum ReplacementApplier {
    static func apply(_ replacements: [Replacement], to text: String) -> String {
        let usable =
            replacements
            .map { (spoken: $0.spoken.trimmingCharacters(in: .whitespaces), written: $0.written) }
            .filter { !$0.spoken.isEmpty }
            .sorted { $0.spoken.count > $1.spoken.count }

        var result = text
        for replacement in usable {
            let pattern =
                #"(?<![\p{L}\p{N}])"# + NSRegularExpression.escapedPattern(for: replacement.spoken)
                + #"(?![\p{L}\p{N}])"#
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(
                in: result, range: range,
                withTemplate: NSRegularExpression.escapedTemplate(for: replacement.written))
        }
        return result
    }
}
