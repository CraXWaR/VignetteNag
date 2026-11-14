import Foundation
import Testing
@testable import VignetteCore

private func entry(_ message: String) -> LogEntry {
    LogEntry(category: .app, message: message)
}

@Test func addEntryKeepsEverythingUnderTheLimit() {
    var log: [LogEntry] = []
    log = addEntry(entry("first"), to: log)
    log = addEntry(entry("second"), to: log)
    #expect(log.map(\.message) == ["first", "second"])
}

@Test func addEntryDropsTheOldestBeyondTheLimit() {
    var log: [LogEntry] = []
    for number in 1...201 {
        log = addEntry(entry("entry \(number)"), to: log)
    }
    #expect(log.count == 200)
    #expect(log.first?.message == "entry 2")   // "entry 1" was dropped
    #expect(log.last?.message == "entry 201")  // the newest is kept
}

@Test func addEntryUsesACustomLimit() {
    let log = addEntry(entry("c"), to: [entry("a"), entry("b")], keepingLast: 2)
    #expect(log.map(\.message) == ["b", "c"])
}

@Test func logSurvivesAJSONRoundTrip() throws {
    let log = [
        LogEntry(category: .app, message: "Launched in the background"),
        LogEntry(category: .alarm, message: "Burst started"),
    ]
    let data = try JSONEncoder().encode(log)
    #expect(try JSONDecoder().decode([LogEntry].self, from: data) == log)
}
