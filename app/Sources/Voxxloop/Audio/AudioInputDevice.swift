import CoreAudio

/// A device that can record, as Core Audio lists it.
struct AudioInputDevice: Equatable, Hashable, Sendable, Identifiable {
    /// Changes when the device is reconnected; `uid` does not.
    let deviceID: AudioDeviceID
    /// Stable across reconnects and restarts, so this is what the settings store.
    let uid: String
    let name: String

    var id: String { uid }
}
