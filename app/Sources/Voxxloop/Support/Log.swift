import Foundation
import os

/// Logging and signposts. Log states and timings only, never transcript text,
/// captured context or the API key.
enum Log {
    static let subsystem = "de.baseloop.voxxloop"

    static let dictation = Logger(subsystem: subsystem, category: "dictation")
    static let audio = Logger(subsystem: subsystem, category: "audio")
    static let transcription = Logger(subsystem: subsystem, category: "transcription")
    static let insertion = Logger(subsystem: subsystem, category: "insertion")
    static let hotkey = Logger(subsystem: subsystem, category: "hotkey")
    static let cleanup = Logger(subsystem: subsystem, category: "cleanup")
    static let settings = Logger(subsystem: subsystem, category: "settings")
    static let quickActions = Logger(subsystem: subsystem, category: "quickactions")

    static let signposter = OSSignposter(subsystem: subsystem, category: .pointsOfInterest)

    /// Logs how long a step took. Debug builds also print it to stdout.
    static func timing(_ step: StaticString, since start: ContinuousClock.Instant, logger: Logger = dictation) {
        guard !TestEnvironment.isActive else { return }
        let elapsed = ContinuousClock.now - start
        let milliseconds = Int(elapsed / .milliseconds(1))
        // Notice level, so the timings stay in the log for `make timings`.
        logger.notice("\(step, privacy: .public): \(milliseconds) ms")
        #if DEBUG
            print("[timing] \(step): \(milliseconds) ms")
        #endif
    }
}
