import Foundation
import Observation
import OSLog
import VignetteCore

private let logger = Logger(subsystem: "VignetteNag", category: "eventlog")

/// The in-app event log: the last 200 important events, saved to a file so you can
/// read afterwards what happened while the app ran in the background.
@MainActor
@Observable
final class EventLog {
    static let shared = EventLog()

    /// Oldest first. Only `add` changes it.
    private(set) var entries: [LogEntry]

    private let fileURL = URL.applicationSupportDirectory.appending(path: "event-log.json")

    private init() {
        entries = Self.load(from: fileURL)
    }

    /// Records an event, sends it to Logger too, and saves the file right away.
    func add(_ category: LogCategory, _ message: String) {
        Logger(subsystem: "VignetteNag", category: category.rawValue)
            .info("\(message, privacy: .public)")
        entries = addEntry(LogEntry(category: category, message: message), to: entries)
        save()
    }

    /// Deletes every entry, then records that the log was cleared.
    func clear() {
        entries = []
        add(.app, "Log cleared")
    }

    private func save() {
        do {
            // Application Support doesn't exist until an app creates it.
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(entries)
            // .atomic writes a temporary file first, so the file is never half-written.
            try data.write(to: fileURL, options: .atomic)
        } catch {
            logger.error("Could not save event log: \(error, privacy: .public)")
        }
    }

    private static func load(from url: URL) -> [LogEntry] {
        guard let data = try? Data(contentsOf: url) else { return [] }  // no file yet
        do {
            return try JSONDecoder().decode([LogEntry].self, from: data)
        } catch {
            logger.error("Could not read event log: \(error, privacy: .public)")
            return []
        }
    }
}
