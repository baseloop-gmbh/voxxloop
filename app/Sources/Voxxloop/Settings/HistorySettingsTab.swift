import SwiftUI

struct HistorySettingsTab: View {
    /// How many matching entries are listed at first, and how many more each time.
    static let pageSize = 100

    let history: DictationHistory
    let modes: ModeStore
    let reprocessor: HistoryReprocessor
    let player: RecordingPlayer
    let agentAccess: AgentAccessSettings

    @State private var isConfirmingClear = false
    @State private var query = ""
    @State private var filter: HistoryFilter = .all
    @State private var period: HistoryPeriod = .anyTime
    @State private var from = Date.now
    @State private var to = Date.now
    @State private var visibleCount = HistorySettingsTab.pageSize
    @State private var isPickingRange = false

    var body: some View {
        @Bindable var history = history

        GlassForm {
            GlassSection {
                Toggle("Keep recent dictations", isOn: $history.isEnabled)
                if history.isEnabled {
                    Toggle("Keep app and window title", isOn: $history.keepsTarget)
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(
                        "Every dictation is kept, on this Mac only. Turning this off stops keeping new ones; the kept ones stay until you clear them."
                    )
                    if history.isEnabled {
                        Text(
                            "The window title often names the project, the document or the subject of an email you dictated into."
                        )
                    }
                }
                .settingsFooter()
            }

            HistoryAudioSection(history: history, player: player)

            if history.isEnabled || !history.entries.isEmpty {
                AgentAccessSection(access: agentAccess, modes: modes)
            }

            if !history.entries.isEmpty {
                searchBar
            }

            GlassSection {
                if history.entries.isEmpty {
                    Text("No dictations kept.")
                        .foregroundStyle(GlassColor.secondaryText)
                        .glassRow()
                } else {
                    let shown = history.entries(
                        matching: query, filter: filter, in: period.interval(from: from, to: to))
                    if shown.isEmpty {
                        Text("No matching dictations.")
                            .foregroundStyle(GlassColor.secondaryText)
                            .glassRow()
                    }
                    ForEach(shown.prefix(visibleCount)) { entry in
                        HistoryEntryRow(
                            entry: entry, history: history, modes: modes, reprocessor: reprocessor, player: player)
                    }
                    if shown.count > visibleCount {
                        Button("Show More") { visibleCount += Self.pageSize }
                            .glassRow()
                    }
                }
            } header: {
                Text("Recent Dictations")
            }

            Button("Clear History…", role: .destructive) { isConfirmingClear = true }
                .buttonStyle(GlassButtonStyle(kind: .destructive))
                .disabled(history.entries.isEmpty)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .settingsPage()
        .onDisappear { player.stop() }
        .onChange(of: history.filters) { _, filters in
            // A mode filter whose entries are gone would show nothing.
            if !filters.contains(filter) { filter = .all }
        }
        .onChange(of: query) { visibleCount = Self.pageSize }
        .onChange(of: filter) { visibleCount = Self.pageSize }
        .onChange(of: period) { visibleCount = Self.pageSize }
        .confirmationDialog("Clear the history?", isPresented: $isConfirmingClear) {
            Button("Clear History", role: .destructive) {
                player.stop()
                history.clear()
            }
        } message: {
            Text("The kept dictations and their audio are deleted from this Mac.")
        }
    }

    /// The search field keeps its width: both menus next to it have a fixed one, and the
    /// date range opens in a popover instead of a row of its own.
    private var searchBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(GlassColor.secondaryText)
                TextField("Search", text: $query, prompt: Text("Search"))
                    .labelsHidden()
            }
            .glassField()
            // Wide enough for "Gesamter Zeitraum" and a range across two months.
            periodMenu
            filterMenu
        }
    }

    private var filterMenu: some View {
        GlassMenu(filterTitle, width: 150) {
            Picker("Show", selection: $filter) {
                ForEach(history.filters.filter(\.isGeneral), id: \.self) { filter in
                    switch filter {
                    case .cleanedUp: Text("Cleaned Up").tag(filter)
                    case .all, .model, .mode: Text("All Dictations").tag(filter)
                    }
                }
                filterSection("Model", history.filters.filter(\.isModel))
                filterSection("Mode", history.filters.filter(\.isMode))
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
        .accessibilityLabel(Text("Show"))
        .accessibilityValue(Text(verbatim: filterTitle))
    }

    private var filterTitle: String {
        switch filter {
        case .all: String(localized: "All Dictations")
        case .cleanedUp: String(localized: "Cleaned Up")
        case .model, .mode: filter.name ?? ""
        }
    }

    /// The filters of one kind under their heading; nothing when there are none.
    @ViewBuilder
    private func filterSection(_ title: LocalizedStringKey, _ filters: [HistoryFilter]) -> some View {
        if !filters.isEmpty {
            Section(title) {
                ForEach(filters, id: \.self) { filter in
                    Text(verbatim: filter.name ?? "").tag(filter)
                }
            }
        }
    }

    private var periodMenu: some View {
        GlassMenu(periodTitle, width: 200) {
            Picker("Period", selection: $period) {
                Text("Any Time").tag(HistoryPeriod.anyTime)
                Text("Today").tag(HistoryPeriod.today)
                Text("Last 7 Days").tag(HistoryPeriod.lastSevenDays)
                Text("Last 30 Days").tag(HistoryPeriod.lastThirtyDays)
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Divider()
            Button("Date Range…") { isPickingRange = true }
        }
        .accessibilityLabel(Text("Period"))
        .accessibilityValue(Text(verbatim: periodTitle))
        .popover(isPresented: $isPickingRange, arrowEdge: .bottom) {
            dateRange
        }
    }

    private var periodTitle: String {
        switch period {
        case .anyTime: String(localized: "Any Time")
        case .today: String(localized: "Today")
        case .lastSevenDays: String(localized: "Last 7 Days")
        case .lastThirtyDays: String(localized: "Last 30 Days")
        case .custom:
            if Calendar.current.isDate(from, inSameDayAs: to) {
                from.formatted(date: .abbreviated, time: .omitted)
            } else {
                (min(from, to)..<max(from, to)).formatted(date: .abbreviated, time: .omitted)
            }
        }
    }

    private var dateRange: some View {
        Form {
            DatePicker("From", selection: $from, displayedComponents: .date)
            DatePicker("To", selection: $to, displayedComponents: .date)
        }
        .padding(16)
        .frame(width: 260)
        .onAppear { period = .custom }
        .onChange(of: from) { period = .custom }
        .onChange(of: to) { period = .custom }
    }
}
