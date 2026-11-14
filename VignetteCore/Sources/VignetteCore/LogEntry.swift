import Foundation

/// Which part of the app an event log entry is about.
public enum LogCategory: String, Codable, CaseIterable, Sendable {
    case app
    case vignette
    case alarm
    case location
}

/// One line in the event log.
public struct LogEntry: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let date: Date
    public let category: LogCategory
    public let message: String

    public init(id: UUID = UUID(), date: Date = .now, category: LogCategory, message: String) {
        self.id = id
        self.date = date
        self.category = category
        self.message = message
    }
}

/// How many entries the event log keeps.
public let logEntryLimit = 200

/// Adds `entry` at the end (entries are oldest first) and drops the oldest ones
/// beyond `limit`.
public func addEntry(_ entry: LogEntry, to entries: [LogEntry], keepingLast limit: Int = logEntryLimit) -> [LogEntry] {
    Array((entries + [entry]).suffix(limit))
}
