import Foundation
import Testing
@testable import VignetteCore

private func vignette(type: VignetteType = .monthly, start: Date, expiry: Date) -> Vignette {
    Vignette(plate: "CA1234AB", type: type, start: start, expiry: expiry)
}

/// 1–31 March 2027, expiring at 23:59:59.
private let march = vignette(start: sofia(2027, 3, 1), expiry: sofia(2027, 3, 31, 23, 59, 59))

@Test func monthlyGetsAllThree() {
    let result = reminders(for: march, now: sofia(2027, 3, 10))
    #expect(result == [
        Reminder(kind: .sevenDays, date: sofia(2027, 3, 24, 18)),
        Reminder(kind: .oneDay, date: sofia(2027, 3, 30, 18)),
        // Expires at 23:59, so the reminder waits for 09:00 the next morning.
        Reminder(kind: .expired, date: sofia(2027, 4, 1, 9)),
    ])
}

@Test func pastRemindersAreDropped() {
    let result = reminders(for: march, now: sofia(2027, 3, 25))
    #expect(result.map(\.kind) == [.oneDay, .expired])
}

@Test func nothingLeftAfterTheExpiredReminder() {
    #expect(reminders(for: march, now: sofia(2027, 4, 2)).isEmpty)
}

@Test func weeklySkipsSevenDays() {
    // Monday 1 March 10:00 to Monday 8 March 10:00: "7 days" would be on the start day.
    let weekly = vignette(type: .weekly, start: sofia(2027, 3, 1, 10), expiry: sofia(2027, 3, 8, 10))
    #expect(reminders(for: weekly, now: sofia(2027, 3, 1, 10)) == [
        Reminder(kind: .oneDay, date: sofia(2027, 3, 7, 18)),
        Reminder(kind: .expired, date: sofia(2027, 3, 8, 10)),  // daytime: exact moment
    ])
}

@Test func weekendGetsOneDayAndExpired() {
    // Friday 5 March 12:00 to Sunday 7 March 23:59:59.
    let weekend = vignette(type: .weekend, start: sofia(2027, 3, 5, 12), expiry: sofia(2027, 3, 7, 23, 59, 59))
    #expect(reminders(for: weekend, now: sofia(2027, 3, 5, 12)) == [
        Reminder(kind: .oneDay, date: sofia(2027, 3, 6, 18)),
        Reminder(kind: .expired, date: sofia(2027, 3, 8, 9)),
    ])
}

@Test(arguments: [
    // (expiry hour, minute, expected reminder day offset, hour, minute)
    (14, 30, 0, 14, 30),  // daytime: the exact moment
    (8, 0, 0, 8, 0),      // 08:00 counts as daytime
    (21, 59, 0, 21, 59),  // still daytime
    (22, 0, 1, 9, 0),     // night: next morning
    (3, 14, 0, 9, 0),     // early morning: 09:00 the same day
])
func expiredReminderAvoidsTheNight(hour: Int, minute: Int, dayOffset: Int, expectedHour: Int, expectedMinute: Int) {
    let expiry = sofia(2027, 6, 10, hour, minute)
    #expect(expiredReminderDate(for: expiry) == sofia(2027, 6, 10 + dayOffset, expectedHour, expectedMinute))
}

@Test func remindersStayAt18AcrossTheClockChange() {
    // Clocks go forward on Sunday 28 March 2027; both reminders must still be 18:00 Sofia.
    let april = vignette(start: sofia(2027, 3, 2), expiry: sofia(2027, 4, 2, 23, 59, 59))
    let result = reminders(for: april, now: sofia(2027, 3, 10))
    #expect(result.prefix(2).map(\.date) == [sofia(2027, 3, 26, 18), sofia(2027, 4, 1, 18)])
}

@Test func reminderIDsAreUnique() {
    let ids = ReminderKind.allCases.map(\.rawValue)
    #expect(Set(ids).count == ids.count)
}
