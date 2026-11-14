import SwiftUI

/// The whole event log, newest first. Opens from "Show more" on the Debug tab.
struct EventLogSheet: View {
    private let log = EventLog.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(log.entries.reversed()) { entry in
                LogEntryRow(entry: entry)
            }
            .navigationTitle("Event log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    // A toolbar shows just the X; "Close" is read out by VoiceOver.
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }
}
