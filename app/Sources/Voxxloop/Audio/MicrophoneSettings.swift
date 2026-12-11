import CoreAudio
import Foundation
import Observation

/// Which microphone to record from: the system default (`nil`) or a fixed device. Keeps
/// the device list current while devices come and go.
@MainActor
@Observable
final class MicrophoneSettings {
    private static let uidKey = "microphoneUID"
    private static let nameKey = "microphoneName"

    /// The chosen device, or `nil` for the system default.
    var preferredUID: String? {
        didSet {
            defaults.set(preferredUID, forKey: Self.uidKey)
            let name = preferredUID.flatMap { uid in devices.first { $0.uid == uid }?.name }
            defaults.set(name, forKey: Self.nameKey)
            preferredName = name
        }
    }

    /// The chosen device's name as last seen, to show it while it is not connected.
    private(set) var preferredName: String?
    private(set) var devices: [AudioInputDevice] = []

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var listening = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        preferredUID = defaults.string(forKey: Self.uidKey)
        preferredName = defaults.string(forKey: Self.nameKey)
    }

    var isPreferredConnected: Bool {
        guard let preferredUID else { return true }
        return devices.contains { $0.uid == preferredUID }
    }

    /// Reads the devices and follows changes to the list.
    func startObservingDevices() {
        refresh()
        guard !listening else { return }
        listening = true
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main) {
            [weak self] _, _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func refresh() {
        devices = AudioDevices.inputDevices()
    }
}
