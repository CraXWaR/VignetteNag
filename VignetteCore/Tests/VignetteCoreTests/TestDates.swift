import Foundation

/// Builds a moment from Sofia clock time, so tests read like the rules they check.
func sofia(
    _ year: Int, _ month: Int, _ day: Int,
    _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0
) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Sofia")!
    let components = DateComponents(
        year: year, month: month, day: day,
        hour: hour, minute: minute, second: second
    )
    return calendar.date(from: components)!
}
