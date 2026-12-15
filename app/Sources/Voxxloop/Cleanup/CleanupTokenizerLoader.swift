import Foundation
import MLXLMCommon
import WhisperKit

/// Reads the tokenizer files in a model folder.
struct CleanupTokenizerLoader: TokenizerLoader {
    func load(from directory: URL) async throws -> any MLXLMCommon.Tokenizer {
        // Not strict: the tokenizer class a model names may be newer than the engine's
        // list, while its files are the byte-pair format the engine reads.
        CleanupTokenizer(wrapped: try await AutoTokenizerWrapper.from(modelFolder: directory, strict: false))
    }
}
