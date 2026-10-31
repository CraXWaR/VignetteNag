import SwiftUI

/// UI preview with sample data: the buttons do nothing yet.
struct DebugTab: View {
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
                    Button("Test notification in 5 s", systemImage: "bell") {}
                    Button("Start burst", systemImage: "bell.and.waves.left.and.right") {}
                    Button("Stop burst", systemImage: "bell.slash") {}
                    Button("List pending notifications", systemImage: "list.bullet") {}
                    Button("Simulate leaving the city", systemImage: "car") {}
                } header: {
                    Text("Tools")
                } footer: {
                    Text("Preview with sample data. The buttons do nothing yet.")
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
}
