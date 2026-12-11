/// Catches a model that answered a dictated question instead of cleaning it up: such
/// output is much longer than the input (SPEC section 5).
enum PolishGuard {
    static let maxGrowth = 1.5
    /// Short inputs may grow by a few characters of punctuation.
    static let slack = 20
    /// Room for a greeting and a sign-off from the user's personal style.
    static let styleAllowance = 150

    static func accepts(_ output: String, for input: String, hasStyle: Bool = false) -> Bool {
        guard !output.isEmpty else { return false }
        let extra = hasStyle ? styleAllowance : 0
        let limit = max(Int(Double(input.count) * maxGrowth), input.count + slack) + extra
        return output.count <= limit
    }
}
