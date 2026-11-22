import Foundation

/// The three expiry reminders. The raw value is the notification id.
public enum ReminderKind: String, CaseIterable, Sendable {
    case sevenDays = "reminder-7d"
    case oneDay = "reminder-1d"
    case expired = "reminder-expired"
}

public struct Reminder: Equatable, Sendable {
    public let kind: ReminderKind
    public let date: Date
}

/// "7 days" and "1 day" reminders fire at this Sofia hour.
let reminderHour = 18

/// The reminders still to come for a vignette, oldest first.
/// Skips ones on or before the vignette's start day (a weekly one gets no "7 days")
/// and ones already in the past.
public func reminders(for vignette: Vignette, now: Date) -> [Reminder] {
    let startDay = vignetteCalendar.startOfDay(for: vignette.start)
    let expiryDay = vignetteCalendar.startOfDay(for: vignette.expiry)

    var result: [Reminder] = []
    for (kind, daysBefore) in [(ReminderKind.sevenDays, 7), (.oneDay, 1)] {
        let day = vignetteCalendar.date(byAdding: .day, value: -daysBefore, to: expiryDay)!
        guard day > startDay else { continue }
        let date = vignetteCalendar.date(bySettingHour: reminderHour, minute: 0, second: 0, of: day)!
        result.append(Reminder(kind: kind, date: date))
    }
    result.append(Reminder(kind: .expired, date: expiredReminderDate(for: vignette.expiry)))

    return result.filter { $0.date > now }
}

/// The expiry moment if it's between 08:00 and 22:00, otherwise the next 09:00.
func expiredReminderDate(for expiry: Date) -> Date {
    let hour = vignetteCalendar.component(.hour, from: expiry)
    if (8..<22).contains(hour) { return expiry }

    let expiryDay = vignetteCalendar.startOfDay(for: expiry)
    // 22:00–23:59 → tomorrow morning; 00:00–07:59 → this morning.
    let morningDay = hour >= 22 ? vignetteCalendar.date(byAdding: .day, value: 1, to: expiryDay)! : expiryDay
    return vignetteCalendar.date(bySettingHour: 9, minute: 0, second: 0, of: morningDay)!
}
