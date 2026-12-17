/// Why a tool gave no result, as one sentence for the agent.
enum HistoryToolError: Error, Equatable {
    case accessOff
    case invalidDate(argument: String)
    case invalidNumber(argument: String)
    case missingArgument(String)
    case notFound

    var message: String {
        switch self {
        case .accessOff:
            "Access is switched off. The user can allow it in voxxloop under Settings > History > AI Agents."
        case .invalidDate(let argument):
            "\"\(argument)\" must be a date such as 2026-01-31 or a time such as 2026-01-31T14:00:00+01:00."
        case .invalidNumber(let argument): "\"\(argument)\" must be a whole number that is not negative."
        case .missingArgument(let argument): "\"\(argument)\" is missing."
        case .notFound: "No dictation with this ID, or it is in a mode the user keeps from agents."
        }
    }
}
