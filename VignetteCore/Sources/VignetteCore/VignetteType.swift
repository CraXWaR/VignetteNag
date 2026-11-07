import Foundation

/// The vignette durations sold in Bulgaria.
public enum VignetteType: String, Codable, CaseIterable, Sendable {
    case weekend
    case weekly
    case monthly
    case quarterly
    case annual
}

/// The expiry to prefill in the form. It's only a suggestion: the user can edit it to
/// match their BG TOLL confirmation.
public func suggestedExpiry(type: VignetteType, start: Date) -> Date {
    switch type {
    case .weekend: endOfWeekend(from: start)
    case .weekly: adding(.day, 7, to: start)
    case .monthly: adding(.month, 1, to: start)
    case .quarterly: adding(.month, 3, to: start)
    case .annual: adding(.year, 1, to: start)
    }
}

/// The coming Sunday at 23:59:59, or today if `start` is already a Sunday. The seconds
/// keep the whole 23:59 minute valid.
private func endOfWeekend(from start: Date) -> Date {
    // Calendar weekdays run from Sunday = 1 to Saturday = 7.
    let weekday = vignetteCalendar.component(.weekday, from: start)
    let daysUntilSunday = (8 - weekday) % 7
    let sunday = adding(.day, daysUntilSunday, to: start)
    // Force unwrap: 23:59:59 always exists, since daylight saving changes in Sofia
    // happen in the small hours of the night.
    return vignetteCalendar.date(bySettingHour: 23, minute: 59, second: 59, of: sunday)!
}

private func adding(_ component: Calendar.Component, _ value: Int, to date: Date) -> Date {
    // Force unwrap: adding a small amount to a Gregorian date always gives a result.
    vignetteCalendar.date(byAdding: component, value: value, to: date)!
}
