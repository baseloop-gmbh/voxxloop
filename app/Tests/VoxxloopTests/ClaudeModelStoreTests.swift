import Foundation
import Testing

@testable import Voxxloop

/// The list of Claude models: how it is read, kept, and when it is not loaded.
@MainActor
@Suite(.serialized)
struct ClaudeModelStoreTests {
    /// Counts the requests of a store and can let them fail.
    private final class Server: @unchecked Sendable {
        private let lock = NSLock()
        private var requests: [URLRequest] = []
        private var status = 200

        var received: [URLRequest] { lock.withLock { requests } }
        func answer(with status: Int) { lock.withLock { self.status = status } }

        func fetch(_ request: URLRequest) throws -> (Data, URLResponse) {
            let status = lock.withLock {
                requests.append(request)
                return self.status
            }
            return try ClaudeModelStore.reply(ClaudeModelStore.sampleReply, status: status, to: request)
        }
    }

    private let defaults: UserDefaults
    private let settings: CleanupSettings
    private let server = Server()

    init() {
        defaults = UserDefaults(suiteName: "ClaudeModelStoreTests") ?? .standard
        defaults.removePersistentDomain(forName: "ClaudeModelStoreTests")
        settings = CleanupSettings(defaults: defaults)
    }

    private func makeStore(key: String? = "sk-ant-test") -> ClaudeModelStore {
        ClaudeModelStore(
            keyStore: FakeAPIKeyStore(key: key), settings: settings, defaults: defaults,
            fetch: { [server] in try server.fetch($0) })
    }

    @Test func readsTheListWithWhatEachModelAccepts() async throws {
        let store = makeStore()
        await store.loadIfNeeded()

        #expect(store.models.map(\.name).first == "Claude Sonnet 5.5")
        #expect(
            store.model(id: "claude-sonnet-5-5")?.capabilities
                == .init(efforts: ["low", "medium"], thinkingOff: "between_tools"))
        #expect(
            store.model(id: "claude-opus-5-5")?.capabilities == .init(efforts: ["low", "medium"], thinkingOff: nil))
        #expect(store.model(id: "claude-haiku-5-5")?.capabilities == nil)
        // Listed with its date, typed without.
        let old = try #require(store.model(id: "claude-haiku-4-5"))
        #expect(old.isDeprecated)
        #expect(old.capabilities == .init(efforts: [], thinkingOff: "disabled"))
        #expect(store.model(id: "claude-haiku-4") == nil)

        let request = try #require(server.received.first)
        #expect(request.url?.path() == "/v1/models")
        #expect(request.value(forHTTPHeaderField: "x-api-key") == "sk-ant-test")
        #expect(request.value(forHTTPHeaderField: "anthropic-version") == ClaudePolisher.apiVersion)
    }

    @Test func retiringModelsAreNotOffered() async {
        let store = makeStore()
        #expect(store.choices(chosen: "", forCleanup: false).map(\.id) == [CleanupSettings.defaultModel])

        await store.load()
        let offered = ["claude-sonnet-5-5", "claude-opus-5-5", "claude-haiku-5-5"]
        #expect(store.choices(chosen: "", forCleanup: false).map(\.id) == offered)
        // One in use stays visible, with its name.
        let choices = store.choices(chosen: "claude-haiku-4-5", forCleanup: false)
        #expect(choices.map(\.id) == offered + ["claude-haiku-4-5"])
        #expect(choices.last?.name == "Claude Haiku 4.5")
        #expect(choices.last?.isDeprecated == true)
    }

    @Test func cleanupOffersOnlyModelsThatCanSkipThinking() async {
        let store = makeStore()
        await store.load()

        #expect(
            store.choices(chosen: "", forCleanup: true).map(\.id) == ["claude-sonnet-5-5", "claude-haiku-5-5"])
        // Chosen before, or typed: it stays visible.
        #expect(store.choices(chosen: "claude-opus-5-5", forCleanup: true).last?.name == "Claude Opus 5.5")
    }

    @Test func isLoadedOncePerLaunchAndKept() async {
        let store = makeStore()
        await store.loadIfNeeded()
        await store.loadIfNeeded()
        #expect(server.received.count == 1)
        #expect(makeStore().models == store.models)
    }

    @Test func nothingIsSentWithLocalOnlyOrWithoutAKey() async {
        settings.isLocalOnly = true
        await makeStore().load()
        settings.isLocalOnly = false
        await makeStore(key: nil).load()
        #expect(server.received.isEmpty)
    }

    @Test func aFailureKeepsTheOldListAndIsTriedAgain() async {
        await makeStore().load()
        let store = makeStore()
        server.answer(with: 500)
        await store.loadIfNeeded()
        #expect(store.hasFailed)
        #expect(store.models.count == 4)

        server.answer(with: 200)
        await store.loadIfNeeded()
        #expect(!store.hasFailed)
    }

    @Test func removingTheKeyForgetsTheList() async {
        let store = makeStore()
        await store.load()
        store.markMissing("gone")
        store.clear()
        #expect(store.models.isEmpty)
        #expect(!store.isMissing("gone"))
        #expect(makeStore().models.isEmpty)
    }
}
