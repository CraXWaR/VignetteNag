import CoreLocation
import OSLog

private let logger = Logger(subsystem: "VignetteNag", category: "location")

/// One position from iOS, copied out of CLLocation as plain values.
struct LocationFix: Sendable {
    let latitude: Double
    let longitude: Double
    /// In meters: the real position is within this distance of the coordinates.
    let accuracy: Double
    let date: Date

    /// "42.69770, 23.32190", always with dots, whatever the phone's language.
    var coordinatesText: String {
        String(format: "%.5f, %.5f", latitude, longitude)
    }
}

/// Location permission and one-off position fixes.
/// It's an NSObject because Apple's delegate protocols require one.
@MainActor
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    /// What iOS currently allows: not asked, denied, While Using, Always...
    private(set) var status: CLAuthorizationStatus = .notDetermined
    /// False when the user turned off Precise Location (iOS then gives a fuzzy area).
    private(set) var isPrecise = true

    /// The last "Where am I?" result. Kept in memory only.
    private(set) var lastFix: LocationFix?
    /// True from the tap until iOS answers (usually 1–10 s).
    private(set) var isLocating = false
    /// Why the last attempt failed, shown under the button.
    private(set) var fixError: String?

    private let manager = CLLocationManager()

    var isAllowed: Bool {
        status == .authorizedWhenInUse || status == .authorizedAlways
    }

    private override init() {
        super.init()
    }

    /// Called at every launch from AppDelegate.
    func setUp() {
        status = manager.authorizationStatus
        isPrecise = manager.accuracyAuthorization == .fullAccuracy
        // ~10 m is plenty for a city center and arrives in a few seconds.
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.delegate = self
    }

    /// The first popup ("Allow While Using App"). Always is then set in Settings.
    func requestWhenInUse() {
        logger.info("Asking for While Using")
        manager.requestWhenInUseAuthorization()
    }

    /// One position fix. The answer arrives in didUpdateLocations or didFailWithError.
    func requestLocation() {
        guard isAllowed, !isLocating else { return }
        isLocating = true
        fixError = nil
        manager.requestLocation()
    }

    // MARK: - Delegate: iOS calls these

    /// Permission or Precise Location changed (also called once right after setUp).
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Copy out plain values here: they're safe to send to the main actor.
        let status = manager.authorizationStatus
        let isPrecise = manager.accuracyAuthorization == .fullAccuracy
        Task { @MainActor in
            self.update(status: status, isPrecise: isPrecise)
        }
    }

    /// requestLocation's answer. The newest position is the last one.
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let fix = LocationFix(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            accuracy: location.horizontalAccuracy,
            date: location.timestamp
        )
        Task { @MainActor in
            self.received(fix)
        }
    }

    /// No fix. Apple requires this method whenever requestLocation is used.
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        let code = (error as? CLError)?.code
        let message = if code == .locationUnknown {
            "No position found. Try again near a window or outside."
        } else if code == .denied {
            "Location access is denied."
        } else {
            error.localizedDescription
        }
        Task { @MainActor in
            self.failed(message)
        }
    }

    /// Logs only real changes, so the call right after setUp adds nothing.
    private func update(status newStatus: CLAuthorizationStatus, isPrecise newPrecise: Bool) {
        if newStatus != status {
            EventLog.shared.add(.location, "Location access: \(newStatus.title)")
        }
        if newPrecise != isPrecise {
            EventLog.shared.add(.location, newPrecise ? "Precise Location on" : "Precise Location off")
        }
        status = newStatus
        isPrecise = newPrecise
    }

    private func received(_ fix: LocationFix) {
        isLocating = false
        lastFix = fix
        EventLog.shared.add(.location, "Position \(fix.coordinatesText) ± \(Int(fix.accuracy)) m")
    }

    private func failed(_ message: String) {
        isLocating = false
        fixError = message
        EventLog.shared.add(.location, "Position failed: \(message)")
    }
}
