import Foundation
import Testing
@testable import VignetteCore

// MARK: - Weekend rule

// 2026-10-30 is a Friday, so that weekend's Sunday is 2026-11-01.
@Test(arguments: [
    sofia(2026, 10, 30, 12, 0),  // Friday noon
    sofia(2026, 10, 31, 9, 0),   // Saturday
    sofia(2026, 11, 1, 0, 30),   // Sunday, just after midnight in Sofia
    sofia(2026, 11, 1, 23, 0),   // Sunday, late
])
func weekendEndsOnThatSunday(start: Date) {
    let expiry = suggestedExpiry(type: .weekend, start: start)
    #expect(expiry == sofia(2026, 11, 1, 23, 59, 59))
}

@Test func weekendBoughtOnMondayEndsTheFollowingSunday() {
    let expiry = suggestedExpiry(type: .weekend, start: sofia(2026, 11, 2, 10, 0))
    #expect(expiry == sofia(2026, 11, 8, 23, 59, 59))
}

@Test func weekendExpiryIsInSofiaTimeNotUTC() {
    let expiry = suggestedExpiry(type: .weekend, start: sofia(2026, 10, 30, 12, 0))
    // Sofia is UTC+2 in winter. Written as UTC so it can't depend on the test helper.
    #expect(expiry == ISO8601DateFormatter().date(from: "2026-11-01T21:59:59Z"))
}

// MARK: - Simple durations

@Test func simpleDurationsKeepTheSameClockTime() {
    let start = sofia(2026, 5, 10, 14, 30)
    #expect(suggestedExpiry(type: .weekly, start: start) == sofia(2026, 5, 17, 14, 30))
    #expect(suggestedExpiry(type: .monthly, start: start) == sofia(2026, 6, 10, 14, 30))
    #expect(suggestedExpiry(type: .quarterly, start: start) == sofia(2026, 8, 10, 14, 30))
    #expect(suggestedExpiry(type: .annual, start: start) == sofia(2027, 5, 10, 14, 30))
}

// MARK: - Month ends

@Test func monthEndClampsToTheLastDayOfTheShorterMonth() {
    let jan31 = sofia(2026, 1, 31, 10, 0)
    #expect(suggestedExpiry(type: .monthly, start: jan31) == sofia(2026, 2, 28, 10, 0))

    let jan31LeapYear = sofia(2028, 1, 31, 10, 0)
    #expect(suggestedExpiry(type: .monthly, start: jan31LeapYear) == sofia(2028, 2, 29, 10, 0))

    let nov30 = sofia(2026, 11, 30, 10, 0)
    #expect(suggestedExpiry(type: .quarterly, start: nov30) == sofia(2027, 2, 28, 10, 0))

    let leapDay = sofia(2028, 2, 29, 10, 0)
    #expect(suggestedExpiry(type: .annual, start: leapDay) == sofia(2029, 2, 28, 10, 0))
}

// MARK: - Daylight saving

// In 2026 Sofia's clocks go forward on Sunday March 29 and back on Sunday October 25.

@Test func weekAcrossSpringChangeIsOneHourShorter() {
    let start = sofia(2026, 3, 25, 10, 0)
    let expiry = suggestedExpiry(type: .weekly, start: start)
    #expect(expiry == sofia(2026, 4, 1, 10, 0))
    #expect(expiry.timeIntervalSince(start) == 167 * 3600)
}

@Test func weekAcrossAutumnChangeIsOneHourLonger() {
    let start = sofia(2026, 10, 22, 10, 0)
    let expiry = suggestedExpiry(type: .weekly, start: start)
    #expect(expiry == sofia(2026, 10, 29, 10, 0))
    #expect(expiry.timeIntervalSince(start) == 169 * 3600)
}

@Test func weekendEndingOnChangeSundayStillEndsAt2359() {
    let spring = suggestedExpiry(type: .weekend, start: sofia(2026, 3, 27, 12, 0))
    #expect(spring == sofia(2026, 3, 29, 23, 59, 59))

    let autumn = suggestedExpiry(type: .weekend, start: sofia(2026, 10, 23, 12, 0))
    #expect(autumn == sofia(2026, 10, 25, 23, 59, 59))
}
