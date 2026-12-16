import ApplicationServices

/// The trust check for single apps, which macOS has since 27.3. Its constants are looked up
/// while the app runs, so that voxxloop also builds with an SDK that does not have them.
enum TrustCheck {
    /// Stands for every app in place of a bundle identifier; `nil` before macOS 27.3.
    static var allApps: CFString? { constant("kAXTrustedCheckTargetAllApplications") }

    /// - Parameters:
    ///   - target: A bundle identifier, or `allApps`.
    ///   - prompt: Let macOS ask the user if access is missing.
    /// - Returns: Before macOS 27.3 whether voxxloop is trusted at all.
    static func isTrusted(for target: CFString, prompt: Bool = false) -> Bool {
        guard let key = constant("kAXTrustedCheckOptionTargetBundleIdentifier") else { return AXIsProcessTrusted() }
        var options: [CFString: Any] = [key: target]
        if prompt { options["AXTrustedCheckOptionPrompt" as CFString] = true }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    private static func constant(_ name: String) -> CFString? {
        // RTLD_DEFAULT, which Swift does not import: every library the app has loaded.
        let loaded = UnsafeMutableRawPointer(bitPattern: -2)
        return dlsym(loaded, name)?.assumingMemoryBound(to: CFString?.self).pointee
    }
}
