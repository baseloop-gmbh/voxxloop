import Foundation
import Observation

/// Every kept dictation, for the History settings tab and the Recent menu: what was
/// inserted and, when cleanup changed it, what was said. Recording is off by default;
/// when on, every dictation is kept, in a file on this Mac only (`HistoryLog`). Switching
/// it off stops recording and keeps what is there; only the user deletes it.
///
/// With audio switched on as well (`RecordingLibrary`), an entry has a recording under its
/// ID, and a dictation that failed is kept too. Audio can also be kept without texts: the
/// entries then hold none.
@MainActor
@Observable
final class DictationHistory {
    private static let enabledKey = "historyEnabled"
    private static let targetKey = "historyKeepsTarget"

    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Self.enabledKey) }
    }

    /// Whether an entry names the app and the window title. On unless switched off.
    var keepsTarget: Bool {
        didSet { defaults.set(keepsTarget, forKey: Self.targetKey) }
    }

    /// Whether the next dictation needs its target read: without texts none is kept.
    var wantsTarget: Bool { isEnabled && keepsTarget }

    /// Newest first.
    private(set) var entries: [HistoryEntry]

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let log: HistoryLog?
    let recordings: RecordingLibrary
    /// The entry of the last dictation, if its text was kept.
    @ObservationIgnored private var last: HistoryEntry.ID?

    /// - Parameter recordings: Left out, no audio is kept.
    init(
        defaults: UserDefaults = .standard, log: HistoryLog? = .standard, recordings: RecordingLibrary? = nil
    ) {
        self.defaults = defaults
        self.log = log
        self.recordings = recordings ?? RecordingLibrary(defaults: defaults, folder: nil)
        self.isEnabled = defaults.bool(forKey: Self.enabledKey)
        self.keepsTarget = defaults.object(forKey: Self.targetKey) as? Bool ?? true
        self.entries = (log?.read() ?? []).reversed()
    }

    func record(_ dictation: InsertedDictation, at date: Date = .now) {
        add(
            HistoryEntry(
                text: dictation.text,
                transcript: dictation.transcript == dictation.text ? nil : dictation.transcript,
                modeID: dictation.modeID,
                modeName: dictation.modeName,
                cleanupModel: dictation.cleanupModel,
                date: date,
                target: dictation.target),
            recording: dictation.recording)
        last = isEnabled ? entries.first?.id : nil
    }

    /// Called when another version of the last dictation took its place in the app: the
    /// entry then holds the text that is there.
    func replaceLast(_ old: String, with new: DictationText) {
        guard let last, let index = entries.firstIndex(where: { $0.id == last }), entries[index].text == old
        else { return }
        // Without a transcript, the text is what was said.
        let spoken = entries[index].transcript ?? entries[index].text
        entries[index].text = new.text
        entries[index].transcript = new.text == spoken ? nil : spoken
        entries[index].cleanupModel = new.model
        save()
    }

    /// Adds an entry if texts are kept or there is audio for it; the text only if texts are.
    private func add(_ new: HistoryEntry, recording: Recording?) {
        guard isEnabled || recording != nil else { return }
        var entry = isEnabled ? new : new.withoutText
        if let recording {
            entry.id = recording.id
            entry.recording = recording.details
        }
        entries.insert(entry, at: 0)
        log?.append(entry)
        deleteExpiredAudio(now: entry.date)
    }

    func hasAudio(_ entry: HistoryEntry) -> Bool {
        recordings.files[entry.id] != nil
    }

    /// The kept entries from the interval that pass the filter and contain the query in
    /// what was said, in what was inserted or in the app and window title, ignoring case
    /// and accents. Newest first.
    func entries(matching query: String, filter: HistoryFilter, in interval: DateInterval? = nil) -> [HistoryEntry] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return entries.filter { entry in
            if let interval, entry.date < interval.start || entry.date >= interval.end { return false }
            guard filter.includes(entry) else { return false }
            guard !query.isEmpty else { return true }
            return entry.text.localizedStandardContains(query)
                || entry.transcript?.localizedStandardContains(query) == true
                || entry.target?.summary?.localizedStandardContains(query) == true
        }
    }

    /// The filters that fit the kept entries: all, cleaned up if any were, each model
    /// that occurs, newest first, and each mode that occurs, by its newest name.
    var filters: [HistoryFilter] {
        var filters: [HistoryFilter] = [.all]
        if entries.contains(where: \.wasCleanedUp) {
            filters.append(.cleanedUp)
        }
        var models: Set<String> = []
        for entry in entries {
            guard let model = entry.cleanupModel, models.insert(model).inserted else { continue }
            filters.append(.model(model))
        }
        var seen: Set<String> = []
        for entry in entries {
            guard let id = entry.modeID, let name = entry.modeName, seen.insert(id).inserted else { continue }
            filters.append(.mode(id: id, name: name))
        }
        return filters
    }

    /// Deletes everything, the audio too.
    func clear() {
        recordings.delete(Array(recordings.files.keys))
        entries = []
        log?.delete()
    }

    /// Deletes one dictation with its audio.
    func delete(_ id: HistoryEntry.ID) {
        guard entries.contains(where: { $0.id == id }) else { return }
        recordings.delete([id])
        entries.removeAll { $0.id == id }
        save()
    }

    // MARK: Audio

    /// The kept dictations with audio that a rule covers.
    func entriesWithAudio(matching rule: RecordingRule, now: Date = .now) -> [HistoryEntry] {
        entries.filter { hasAudio($0) && rule.includes($0, now: now) }
    }

    /// Deletes the audio of these dictations and keeps their texts. An entry that was
    /// nothing but its audio goes with it.
    func deleteAudio(of ids: Set<HistoryEntry.ID>) {
        guard !ids.isEmpty else { return }
        recordings.delete(ids)
        let count = entries.count
        entries.removeAll { ids.contains($0.id) && $0.text.isEmpty }
        if entries.count != count { save() }
    }

    func deleteAudio(matching rule: RecordingRule, now: Date = .now) {
        deleteAudio(of: Set(entriesWithAudio(matching: rule, now: now).map(\.id)))
    }

    /// Deletes the audio that has reached the age chosen in the settings; none by default.
    func deleteExpiredAudio(now: Date = .now) {
        guard let days = recordings.deletesAfterDays else { return }
        deleteAudio(matching: RecordingRule(days: days), now: now)
    }

    /// Finds the recordings on disk, at launch. One without an entry belongs to a dictation
    /// during which the app ended: it gets an entry, so that it can be transcribed.
    func loadRecordings() async {
        let found = await recordings.scan()
        let known = Set(entries.map(\.id))
        let lost = found.filter { !known.contains($0.key) }
        for (id, file) in lost.sorted(by: { $0.value.created < $1.value.created }) {
            let entry = HistoryEntry(
                id: id, text: "", date: file.created,
                recording: RecordingDetails(duration: RecordingCodec.duration(of: file.url) ?? 0),
                failure: .interrupted)
            entries.insert(entry, at: entries.firstIndex { $0.date <= entry.date } ?? entries.endIndex)
            log?.append(entry)
        }
        deleteExpiredAudio()
    }

    /// Takes over what a kept recording gave when it was processed again. While texts are
    /// not kept, an entry without one stays without one.
    func apply(_ result: ReprocessedDictation, to id: HistoryEntry.ID) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        var entry = entries[index]
        entry.modeID = result.modeID
        entry.modeName = result.modeName
        entry.failure = nil
        entry.recording?.speechModel = result.speechModel
        entry.recording?.language = result.language
        if isEnabled || !entry.text.isEmpty {
            entry.text = result.text
            entry.transcript = result.transcript == result.text ? nil : result.transcript
            entry.cleanupModel = result.cleanupModel
        }
        entries[index] = entry
        save()
    }

    private func save() {
        log?.replace(with: entries.reversed())
    }
}

extension DictationHistory: RecordingKeeper {
    var isKeepingAudio: Bool { recordings.isEnabled }

    func takeOffer() -> Bool { recordings.takeOffer() }

    func save(_ audio: [Float], details: RecordingDetails) async -> RecordingSaveResult {
        await recordings.save(audio, details: details)
    }

    func discard(_ recording: Recording) {
        recordings.delete([recording.id])
    }

    func keep(_ dictation: UnfinishedDictation) {
        add(
            HistoryEntry(
                text: dictation.text, transcript: dictation.transcript, modeID: dictation.modeID,
                modeName: dictation.modeName, cleanupModel: dictation.cleanupModel, date: .now,
                target: dictation.target, failure: dictation.failure),
            recording: dictation.recording)
    }
}
