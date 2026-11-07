import Foundation
import VignetteCore

extension Date {
    /// This date as on-screen text in Sofia time, e.g. "7 Nov 2026, 14:30", even if
    /// the phone is set to another time zone.
    var sofiaText: String {
        formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, timeZone: vignetteTimeZone))
    }
}
