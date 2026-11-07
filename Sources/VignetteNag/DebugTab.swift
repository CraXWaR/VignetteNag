import SwiftUI

/// Test tools and the event log. Only the test notification works so far; the rest
/// is sample data until later tasks.
struct DebugTab: View {
    /// A short result line under the test button, so a tap never seems to do nothing.
    @State private var testResult: String?
    /// The timer that hides `testResult` again, kept so a new tap can restart it.
    @State private var hideResultTask: Task<Void, Never>?

    private struct SampleEntry: Identifiable {
        let id = UUID()
        let time: String
        let category: String
        let message: String
    }

    // Newest first, the same order the real log will use.
    private let sampleLog = [
        SampleEntry(time: "08:16", category: "alarm", message: "Got it tapped, burst stopped"),
        SampleEntry(time: "08:14", category: "alarm", message: "Burst started"),
        SampleEntry(time: "08:14", category: "location", message: "Left the city, no valid vignette"),
        SampleEntry(time: "08:14", category: "app", message: "Launched in the background"),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("Test notification in 5 s", systemImage: "bell") {
                        // Button actions can't wait, so Task starts the async work.
                        Task {
                            let scheduled = await AlarmService.shared.scheduleTestNotification()
                            showTestResult(scheduled
                                ? "Scheduled. Lock the phone now."
                                : "Not scheduled. Check that notifications are allowed in Settings.")
                        }
                    }
                    if let testResult {
                        Text(testResult)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button("Start burst", systemImage: "bell.and.waves.left.and.right") {}
                    Button("Stop burst", systemImage: "bell.slash") {}
                    Button("List pending notifications", systemImage: "list.bullet") {}
                    Button("Simulate leaving the city", systemImage: "car") {}
                } header: {
                    Text("Tools")
                } footer: {
                    Text("Only the test notification works so far. The other buttons and the log are sample data.")
                }

                Section("Event log") {
                    ForEach(sampleLog) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.message)
                            Text("\(entry.time) · \(entry.category)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Button("Clear log", systemImage: "trash", role: .destructive) {}
                }
            }
            .navigationTitle("Debug")
        }
    }

    /// Shows the message for 5 s, about when the test notification arrives.
    private func showTestResult(_ message: String) {
        testResult = message
        // A second tap cancels the old timer, so its message gets the full 5 s too.
        hideResultTask?.cancel()
        hideResultTask = Task {
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { testResult = nil }
        }
    }
}
