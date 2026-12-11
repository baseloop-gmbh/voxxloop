import Observation

/// The vocabulary, saved as JSON.
@MainActor
@Observable
final class VocabularyStore {
    var vocabulary: Vocabulary {
        didSet { file?.write(vocabulary) }
    }

    @ObservationIgnored private let file: JSONFile<Vocabulary>?

    init(file: JSONFile<Vocabulary>? = .named("vocabulary.json")) {
        self.file = file
        self.vocabulary = file?.read() ?? .starter
    }
}
