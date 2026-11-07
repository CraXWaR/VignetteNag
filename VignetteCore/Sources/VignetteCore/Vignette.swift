import Foundation

/// One saved vignette. `expiry` is the source of truth, however it was entered.
public struct Vignette: Codable, Equatable, Sendable {
    public var plate: String
    public var type: VignetteType
    public var start: Date
    public var expiry: Date

    public init(plate: String, type: VignetteType, start: Date, expiry: Date) {
        self.plate = plate
        self.type = type
        self.start = start
        self.expiry = expiry
    }

    /// The vignette counts as valid at the exact `start` and `expiry` moments.
    public func status(at now: Date) -> VignetteStatus {
        if now < start { return .notStarted }
        if now > expiry { return .expired }
        return .valid(daysLeft: calendarDays(from: now, to: expiry))
    }
}

public enum VignetteStatus: Equatable, Sendable {
    case notStarted
    case valid(daysLeft: Int)
    case expired
}

/// Counts midnights in Sofia rather than dividing hours by 24, because a day can last
/// 23 or 25 hours around a daylight saving change. Expiring later today gives 0.
private func calendarDays(from: Date, to: Date) -> Int {
    let fromDay = vignetteCalendar.startOfDay(for: from)
    let toDay = vignetteCalendar.startOfDay(for: to)
    // Force unwrap: asking for .day always fills in the day count.
    return vignetteCalendar.dateComponents([.day], from: fromDay, to: toDay).day!
}
