import NaturalLanguage
import Testing

@testable import Voxxloop

struct WordClassAssetsTests {
    private struct RequestFailed: Error {}

    @Test func requestsNothingWhenEveryLanguageHasItsWordClasses() async {
        var requested: [NLLanguage] = []
        let results = await WordClassAssets.requestMissing(
            isAvailable: { _ in true },
            request: {
                requested.append($0)
                return .available
            }
        )
        #expect(requested.isEmpty)
        #expect(results.isEmpty)
    }

    @Test func requestsOnlyTheMissingLanguage() async {
        var requested: [NLLanguage] = []
        let results = await WordClassAssets.requestMissing(
            isAvailable: { $0 == .english },
            request: {
                requested.append($0)
                return .available
            }
        )
        #expect(requested == [.german])
        #expect(results == [.german: .available])
    }

    @Test func aFailedRequestCountsAsAnError() async {
        let results = await WordClassAssets.requestMissing(
            isAvailable: { _ in false },
            request: { language in
                if language == .german { throw RequestFailed() }
                return .notAvailable
            }
        )
        #expect(results == [.german: .error, .english: .notAvailable])
    }
}
