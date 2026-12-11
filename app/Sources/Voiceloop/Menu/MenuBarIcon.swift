import SwiftUI

/// The menu bar icon. It is the only feedback until the overlay arrives in M2.
struct MenuBarIcon: View {
    let state: DictationState
    let transcriberStatus: TranscriberStatus

    var body: some View {
        Image(systemName: symbolName)
            .accessibilityLabel(Text("voiceloop"))
    }

    private var symbolName: String {
        switch transcriberStatus {
        case .notPrepared, .downloading, .loading:
            return "arrow.down.circle"
        case .failed:
            return "exclamationmark.triangle"
        case .ready:
            break
        }

        switch state {
        case .idle, .cancelled: return "waveform"
        case .recording: return "record.circle.fill"
        case .transcribing, .inserting: return "ellipsis.circle"
        case .failed: return "exclamationmark.triangle"
        }
    }
}
