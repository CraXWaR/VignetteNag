import SwiftUI
import VignetteCore

/// One event log line: the message, then "3 min ago · alarm".
struct LogEntryRow: View {
    let entry: LogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.message)
            // style: .relative counts up by itself ("3 min, 12 sec").
            Text("\(Text(entry.date, style: .relative)) ago · \(entry.category.rawValue)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
