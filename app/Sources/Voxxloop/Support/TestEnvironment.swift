import Foundation

enum TestEnvironment {
    /// Unit tests run inside the app. They must not download the model, listen for the
    /// hotkey, show the overlay or log timings that would mix with real ones.
    static let isActive = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
}
