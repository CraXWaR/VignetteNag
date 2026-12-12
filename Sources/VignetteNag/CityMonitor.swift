import CoreLocation
import Observation
import OSLog
import VignetteCore

private let logger = Logger(subsystem: "VignetteNag", category: "monitor")

/// Asks iOS to watch the home city circle, even while the app isn't running,
/// and reacts when you leave or come back.
@MainActor
@Observable
final class CityMonitor {
    static let shared = CityMonitor()

    /// What the background watch last knew, for the Home city row.
    enum WatchState: Equatable {
        case noCity
        case watching
        case inside(since: Date)
        case outside(since: Date)
    }

    private(set) var state: WatchState = .noCity

    /// Must be the same at every launch, so iOS hands over the events it kept.
    private static let monitorName = "VignetteNag"
    private static let conditionID = "city"
    /// Exits right after the circle changes are ignored (you may already be outside it).
    private static let gracePeriod: TimeInterval = 60

    private var monitor: CLMonitor?
    private var ignoreExitsUntil: Date?
    /// The last state we acted on; iOS sometimes reports the same one twice.
    /// Starts empty at launch, so the event that woke the app is never dropped.
    private var lastHandledState: CLMonitor.Event.State?

    private init() {}

    /// Called at every launch from AppDelegate, also for background launches.
    func start() {
        Task {
            let monitor = await CLMonitor(Self.monitorName)
            self.monitor = monitor
            await matchSavedCity(monitor)
            do {
                // Runs for the app's whole life: one loop turn per event from iOS.
                for try await event in await monitor.events {
                    await handle(event)
                }
            } catch {
                logger.error("Monitor events stopped: \(error, privacy: .public)")
            }
        }
    }

    /// Called when the city is saved: replaces the watched circle.
    func watch(_ city: CityCircle?) {
        guard let monitor else { return }
        Task {
            await replaceCondition(monitor, with: city)
        }
    }

    /// At launch: keep iOS's circle if it has one (re-adding could lose a waiting event).
    private func matchSavedCity(_ monitor: CLMonitor) async {
        let city = CityStore.shared.city
        guard let record = await monitor.record(for: Self.conditionID) else {
            if city != nil { await replaceCondition(monitor, with: city) }
            return
        }
        if city == nil {
            await replaceCondition(monitor, with: nil)
        } else {
            state = watchState(for: record.lastEvent)
        }
    }

    private func replaceCondition(_ monitor: CLMonitor, with city: CityCircle?) async {
        await monitor.remove(Self.conditionID)
        guard let city else {
            state = .noCity
            return
        }
        let center = CLLocationCoordinate2D(latitude: city.latitude, longitude: city.longitude)
        let condition = CLMonitor.CircularGeographicCondition(center: center, radius: city.radius)
        ignoreExitsUntil = Date.now.addingTimeInterval(Self.gracePeriod)
        // Assume inside: the center is normally set where you stand.
        await monitor.add(condition, identifier: Self.conditionID, assuming: .satisfied)
        lastHandledState = .satisfied
        state = .watching
        EventLog.shared.add(.location, "Watching the city circle (\(city.radiusText))")
    }

    private func handle(_ event: CLMonitor.Event) async {
        guard event.identifier == Self.conditionID else { return }
        guard event.state != lastHandledState else {
            logger.info("Repeated monitor state ignored")
            return
        }
        lastHandledState = event.state
        state = watchState(for: event)

        switch event.state {
        case .unsatisfied:
            if let ignoreExitsUntil, event.date < ignoreExitsUntil {
                EventLog.shared.add(.location, "Outside the circle right after setting it; ignored")
                return
            }
            await ExitHandler.shared.handleCityExit(source: .real)
        case .satisfied:
            EventLog.shared.add(.location, "Entered the city")
            // You came back, so a running alarm has done its job.
            if await AlarmService.shared.isBurstRunning() {
                AlarmService.shared.stopBurst()
            }
        default:
            logger.info("Monitor state unknown")
        }
    }

    private func watchState(for event: CLMonitor.Event) -> WatchState {
        switch event.state {
        case .satisfied: .inside(since: event.date)
        case .unsatisfied: .outside(since: event.date)
        default: .watching
        }
    }
}
