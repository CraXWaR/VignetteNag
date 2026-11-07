import Foundation
import Testing
@testable import VignetteCore

private func vignette(start: Date, expiry: Date) -> Vignette {
    Vignette(plate: "CA1234AB", type: .weekly, start: start, expiry: expiry)
}

@Test func statusAroundTheExactStart() {
    let start = sofia(2026, 5, 10, 14, 30)
    let v = vignette(start: start, expiry: sofia(2026, 5, 17, 14, 30))
    #expect(v.status(at: start.addingTimeInterval(-1)) == .notStarted)
    #expect(v.status(at: start) == .valid(daysLeft: 7))
}

@Test func statusAroundTheExactExpiry() {
    let expiry = sofia(2026, 11, 1, 23, 59, 59)
    let v = vignette(start: sofia(2026, 10, 30, 12, 0), expiry: expiry)
    // The whole 23:59 minute is still valid.
    #expect(v.status(at: sofia(2026, 11, 1, 23, 59, 0)) == .valid(daysLeft: 0))
    #expect(v.status(at: expiry) == .valid(daysLeft: 0))
    #expect(v.status(at: expiry.addingTimeInterval(1)) == .expired)
}

@Test func daysLeftCountsCalendarDaysNotBlocksOf24Hours() {
    let v = vignette(start: sofia(2026, 5, 1), expiry: sofia(2026, 5, 11, 8, 0))
    // Only 9 hours away, but it's tomorrow.
    #expect(v.status(at: sofia(2026, 5, 10, 23, 0)) == .valid(daysLeft: 1))
    #expect(v.status(at: sofia(2026, 5, 11, 7, 0)) == .valid(daysLeft: 0))
}

@Test func daysLeftAcrossSpringDaylightChange() {
    let v = vignette(start: sofia(2026, 3, 1), expiry: sofia(2026, 3, 30, 12, 0))
    // Only 47 real hours away, because March 29 lasts 23 hours. Still 2 days.
    #expect(v.status(at: sofia(2026, 3, 28, 12, 0)) == .valid(daysLeft: 2))
}

@Test func daysLeftAcrossAutumnDaylightChange() {
    let v = vignette(start: sofia(2026, 10, 1), expiry: sofia(2026, 10, 26, 12, 0))
    // 49 real hours away, because October 25 lasts 25 hours. Still 2 days.
    #expect(v.status(at: sofia(2026, 10, 24, 12, 0)) == .valid(daysLeft: 2))
}

@Test func vignetteSurvivesAJSONRoundTrip() throws {
    let v = vignette(start: sofia(2026, 5, 10, 14, 30), expiry: sofia(2026, 5, 17, 14, 30))
    let data = try JSONEncoder().encode(v)
    #expect(try JSONDecoder().decode(Vignette.self, from: data) == v)
}
