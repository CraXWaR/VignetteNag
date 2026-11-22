import Foundation
import Testing
@testable import VignetteCore

/// Valid from 1 March to 31 March 2027, 23:59:59.
private let march = Vignette(
    plate: "CA1234AB", type: .monthly,
    start: sofia(2027, 3, 1), expiry: sofia(2027, 3, 31, 23, 59, 59)
)
private let midMarch = sofia(2027, 3, 15, 12)

private func decide(_ vignette: Vignette?, at now: Date,
                    lastAlarm: Date? = nil, mutedUntil: Date? = nil) -> ExitDecision {
    exitDecision(vignette: vignette, now: now, lastAlarm: lastAlarm, mutedUntil: mutedUntil)
}

@Test func noVignetteAlarms() {
    #expect(decide(nil, at: midMarch) == .alarm)
}

@Test func expiredVignetteAlarms() {
    #expect(decide(march, at: sofia(2027, 4, 1)) == .alarm)
}

@Test func notStartedVignetteAlarms() {
    #expect(decide(march, at: sofia(2027, 2, 28)) == .alarm)
}

@Test func validVignetteNotifies() {
    #expect(decide(march, at: midMarch) == .notify(expiry: march.expiry))
}

@Test func mutedValidVignetteStaysQuiet() {
    #expect(decide(march, at: midMarch, mutedUntil: march.expiry) == .quiet(expiry: march.expiry))
}

@Test func anOldMuteNoLongerApplies() {
    // Muted for February's vignette; March's is not muted.
    #expect(decide(march, at: midMarch, mutedUntil: sofia(2027, 2, 28)) == .notify(expiry: march.expiry))
}

@Test(arguments: [
    // (minutes since the last alarm, expected decision)
    (10.0, ExitDecision.cooldown),
    (29.0, ExitDecision.cooldown),
    (30.0, ExitDecision.alarm),  // exactly 30 min: the cooldown is over
    (31.0, ExitDecision.alarm),
])
func cooldownAfterAnAlarm(minutes: Double, expected: ExitDecision) {
    let now = sofia(2027, 4, 2, 12)
    let lastAlarm = now.addingTimeInterval(-minutes * 60)
    #expect(decide(nil, at: now, lastAlarm: lastAlarm) == expected)
}

@Test func cooldownNeverSilencesAValidExit() {
    let lastAlarm = midMarch.addingTimeInterval(-5 * 60)
    #expect(decide(march, at: midMarch, lastAlarm: lastAlarm) == .notify(expiry: march.expiry))
}
