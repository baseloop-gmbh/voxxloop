/// How alike two strings are, by their characters.
enum TextSimilarity {
    /// 1 for the same string, 0 for nothing in common: one minus the edit distance over
    /// the length of the longer string.
    static func ratio(_ first: String, _ second: String) -> Double {
        let a = Array(first)
        let b = Array(second)
        let longest = max(a.count, b.count)
        guard longest > 0 else { return 1 }
        return 1 - Double(editDistance(a, b)) / Double(longest)
    }

    /// The number of characters to insert, delete or exchange to get from one to the other.
    static func editDistance(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        var current = previous
        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                let exchange = previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)
                current[j] = min(previous[j] + 1, current[j - 1] + 1, exchange)
            }
            swap(&previous, &current)
        }
        return previous[b.count]
    }
}
