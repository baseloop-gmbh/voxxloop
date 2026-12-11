import Foundation

/// The JSON Claude returns when it writes from context (structured output): what to do
/// with the selection, and the text alone. The fixed form keeps "Here is the summary:"
/// out of the text and makes replacing the selection a decision with two answers.
struct WrittenResult: Decodable, Equatable {
    static let replaceSelection = "replace_selection"
    static let newText = "new_text"

    let action: String
    let text: String

    /// The schema sent as `output_config.format`.
    static let format = Format(
        schema: Schema(
            properties: Properties(
                action: Property(
                    description: """
                        \(replaceSelection) if the result is a reworked version of the material itself \
                        (shortened, summarised, rephrased, translated, corrected, reformatted): it takes \
                        the material's place. \(newText) only if the result is a reply or an answer to \
                        the material, or if the transcript was only cleaned up.
                        """,
                    enum: [replaceSelection, newText]),
                text: Property(
                    description: """
                        Only the finished text, exactly as it is to be inserted. Never introduce, \
                        describe or label it: no "Here is", no "The result is", no "Summary:".
                        """,
                    enum: nil)
            )))

    /// Reads the streamed JSON. `nil` if it is not the expected object.
    static func decode(_ output: String) -> PolishResult? {
        guard let data = output.trimmingCharacters(in: .whitespacesAndNewlines).data(using: .utf8),
            let result = try? JSONDecoder().decode(WrittenResult.self, from: data)
        else { return nil }
        let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return PolishResult(text: text, kind: result.action == replaceSelection ? .replacement : .newText)
    }

    struct Format: Encodable {
        let type = "json_schema"
        let schema: Schema
    }

    struct Schema: Encodable {
        let type = "object"
        let properties: Properties
        let required = ["action", "text"]
        let additionalProperties = false
    }

    struct Properties: Encodable {
        let action: Property
        let text: Property
    }

    struct Property: Encodable {
        let type = "string"
        let description: String
        let `enum`: [String]?
    }
}
