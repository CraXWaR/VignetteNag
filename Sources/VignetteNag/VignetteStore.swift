import Foundation
import Observation
import OSLog
import VignetteCore

private let logger = Logger(subsystem: "VignetteNag", category: "store")

/// Keeps the one saved vignette and remembers it between launches.
///
/// `@Observable` lets SwiftUI views redraw by themselves when `vignette` changes.
/// `@MainActor` keeps all reads and writes on the main thread, the same one the UI
/// uses, so Swift 6 can prove there are no data races.
@MainActor
@Observable
final class VignetteStore {
    static let shared = VignetteStore()

    /// nil means no vignette has been saved yet.
    private(set) var vignette: Vignette?

    private static let key = "vignette"

    private init() {
        vignette = Self.load()
    }

    /// Stores the vignette as JSON in UserDefaults, then updates the screen.
    func save(_ newVignette: Vignette) {
        do {
            let data = try JSONEncoder().encode(newVignette)
            UserDefaults.standard.set(data, forKey: Self.key)
            vignette = newVignette
            EventLog.shared.add(.vignette, "Saved \(newVignette.plate), expires \(newVignette.expiry.sofiaText)")
            Task {
                let scheduled = await AlarmService.shared.scheduleReminders(for: newVignette)
                let next = scheduled.first.map { ", next \($0.date.sofiaText)" } ?? ""
                EventLog.shared.add(.vignette, "Reminders scheduled: \(scheduled.count)\(next)")
            }
        } catch {
            logger.error("Could not save vignette: \(error, privacy: .public)")
        }
    }

    private static func load() -> Vignette? {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            logger.info("No saved vignette")
            return nil
        }
        do {
            let vignette = try JSONDecoder().decode(Vignette.self, from: data)
            logger.info("Loaded vignette for \(vignette.plate, privacy: .public)")
            return vignette
        } catch {
            logger.error("Could not read saved vignette: \(error, privacy: .public)")
            return nil
        }
    }
}
