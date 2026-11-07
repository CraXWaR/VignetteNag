import Foundation

/// The time zone for all vignette dates, wherever the device happens to be.
public let vignetteTimeZone = TimeZone(identifier: "Europe/Sofia")!

/// A calendar for doing date math in Sofia time.
let vignetteCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = vignetteTimeZone
    return calendar
}()
