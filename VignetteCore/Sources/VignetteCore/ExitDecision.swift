import Foundation

/// What to do when the user leaves the home city.
public enum ExitDecision: Equatable, Sendable {
    /// No valid vignette: start the alarm burst.
    case alarm
    /// No valid vignette, but an alarm started less than 30 min ago: only log it.
    case cooldown
    /// Valid vignette: one quiet notification.
    case notify(expiry: Date)
    /// Valid vignette, and the user muted these notifications: only log it.
    case quiet(expiry: Date)
}

/// How long after an alarm further exits are only logged.
public let alarmCooldown: TimeInterval = 30 * 60

/// The one rule of the app. Only `.valid` counts; "not started yet" is not valid.
public func exitDecision(vignette: Vignette?, now: Date, lastAlarm: Date?, mutedUntil: Date?) -> ExitDecision {
    if let vignette, case .valid = vignette.status(at: now) {
        return isMuted(until: mutedUntil, at: now) ? .quiet(expiry: vignette.expiry) : .notify(expiry: vignette.expiry)
    }
    if let lastAlarm, now.timeIntervalSince(lastAlarm) < alarmCooldown {
        return .cooldown
    }
    return .alarm
}

/// True while a "mute until expiry" is still running.
public func isMuted(until mutedUntil: Date?, at now: Date) -> Bool {
    guard let mutedUntil else { return false }
    return now < mutedUntil
}
