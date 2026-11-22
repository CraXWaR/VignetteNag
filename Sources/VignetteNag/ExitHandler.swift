import Foundation
import Observation
import VignetteCore

/// The one place that reacts to leaving the home city, real or simulated.
@MainActor
@Observable
final class ExitHandler {
    static let shared = ExitHandler()

    enum Source {
        case real
        case simulated
    }

    /// Valid-exit notifications are muted until this moment (the vignette's expiry).
    private(set) var mutedUntil = UserDefaults.standard.object(forKey: mutedKey) as? Date
    /// When the last alarm started; saved because iOS may relaunch the app between exits.
    private var lastAlarm = UserDefaults.standard.object(forKey: lastAlarmKey) as? Date

    private static let mutedKey = "validExitsMutedUntil"
    private static let lastAlarmKey = "lastAlarm"

    private init() {}

    var notifiesValidExits: Bool {
        !isMuted(until: mutedUntil, at: .now)
    }

    func handleCityExit(source: Source) async {
        let now = Date.now
        let tag = source == .simulated ? " (simulated)" : ""
        let decision = exitDecision(
            vignette: VignetteStore.shared.vignette, now: now,
            lastAlarm: lastAlarm, mutedUntil: mutedUntil
        )

        switch decision {
        case .alarm:
            EventLog.shared.add(.alarm, "Left the city\(tag) without a valid vignette")
            lastAlarm = now
            UserDefaults.standard.set(now, forKey: Self.lastAlarmKey)
            await AlarmService.shared.startBurst()
        case .cooldown:
            EventLog.shared.add(.alarm, "Left the city\(tag) again; alarm already sent in the last 30 min")
        case .notify(let expiry):
            EventLog.shared.add(.location, "Left the city\(tag), vignette valid until \(expiry.sofiaText)")
            await AlarmService.shared.sendValidExitNotice(expiry: expiry)
        case .quiet(let expiry):
            EventLog.shared.add(.location, "Left the city\(tag), vignette valid until \(expiry.sofiaText) (muted)")
        }
    }

    /// Off = muted until the current vignette expires; on = unmuted now.
    func setNotifiesValidExits(_ isOn: Bool) {
        mutedUntil = isOn ? nil : VignetteStore.shared.vignette?.expiry
        UserDefaults.standard.set(mutedUntil, forKey: Self.mutedKey)
        if let mutedUntil {
            EventLog.shared.add(.location, "Valid-exit notifications muted until \(mutedUntil.sofiaText)")
        } else {
            EventLog.shared.add(.location, "Valid-exit notifications on")
        }
    }

    /// Debug only: lets the next simulated exit alarm again right away.
    func resetCooldown() {
        lastAlarm = nil
        UserDefaults.standard.removeObject(forKey: Self.lastAlarmKey)
        EventLog.shared.add(.alarm, "Alarm cooldown reset")
    }
}
