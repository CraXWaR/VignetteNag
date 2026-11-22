import SwiftUI

/// Test tools and the event log.
struct DebugTab: View {
    private let log = EventLog.shared
    /// How many log entries are shown before "Show more".
    private static let visibleEntries = 6

    /// A short result line under the buttons, so a tap never seems to do nothing.
    @State private var result: String?
    /// The timer that hides `result` again, kept so a new tap can restart it.
    @State private var hideResultTask: Task<Void, Never>?
    /// True while the "Clear the event log?" question is showing.
    @State private var isConfirmingClear = false
    /// True while the full log sheet is open.
    @State private var isShowingFullLog = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("Test notification in 5 s", systemImage: "bell") {
                        // Button actions can't wait, so Task starts the async work.
                        Task {
                            let scheduled = await AlarmService.shared.scheduleTestNotification()
                            showResult(scheduled
                                ? "Scheduled. Lock the phone now."
                                : "Not scheduled. Check that notifications are allowed in Settings.")
                        }
                    }
                    Button("Start burst", systemImage: "bell.and.waves.left.and.right") {
                        Task {
                            let started = await AlarmService.shared.startBurst()
                            showResult(started
                                ? "Burst started. Lock the phone now."
                                : "Not started. Check that notifications are allowed in Settings.")
                        }
                    }
                    Button("Stop burst", systemImage: "bell.slash") {
                        AlarmService.shared.stopBurst()
                        showResult("Burst stopped.")
                    }
                    Button("List pending notifications", systemImage: "list.bullet") {
                        Task {
                            showResult(await AlarmService.shared.pendingSummary())
                        }
                    }
                    if let result {
                        Text(result)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button("Simulate leaving the city", systemImage: "car") {
                        Task {
                            await ExitHandler.shared.handleCityExit(source: .simulated)
                            showResult("Simulated. The event log shows what happened.")
                        }
                    }
                    Button("Reset alarm cooldown", systemImage: "arrow.counterclockwise") {
                        ExitHandler.shared.resetCooldown()
                        showResult("Cooldown reset. The next exit can alarm again.")
                    }
                } header: {
                    Text("Tools")
                } footer: {
                    Text("Simulate runs the real exit rule with the saved vignette: no valid vignette → burst, valid → one quiet notification.")
                }

                Section("Event log") {
                    if log.entries.isEmpty {
                        Text("No entries yet")
                            .foregroundStyle(.secondary)
                    }
                    // Stored oldest first; the newest few are shown, newest first.
                    ForEach(log.entries.suffix(Self.visibleEntries).reversed()) { entry in
                        LogEntryRow(entry: entry)
                    }
                    if log.entries.count > Self.visibleEntries {
                        Button("Show more", systemImage: "chevron.down") {
                            isShowingFullLog = true
                        }
                    }
                    Button("Clear log", systemImage: "trash", role: .destructive) {
                        isConfirmingClear = true
                    }
                    .confirmationDialog(
                        "Clear the event log?",
                        isPresented: $isConfirmingClear,
                        titleVisibility: .visible
                    ) {
                        Button("Clear log", role: .destructive) { log.clear() }
                    } message: {
                        Text("All entries are deleted. This can't be undone.")
                    }
                }
            }
            .navigationTitle("Debug")
            .sheet(isPresented: $isShowingFullLog) {
                EventLogSheet()
            }
        }
    }

    /// Shows the message for 5 s.
    private func showResult(_ message: String) {
        result = message
        // A second tap cancels the old timer, so its message gets the full 5 s too.
        hideResultTask?.cancel()
        hideResultTask = Task {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { result = nil }
        }
    }
}
