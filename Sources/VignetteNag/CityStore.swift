import Foundation
import Observation
import OSLog
import VignetteCore

private let logger = Logger(subsystem: "VignetteNag", category: "store")

/// Keeps the one home city circle and remembers it between launches.
@MainActor
@Observable
final class CityStore {
    static let shared = CityStore()

    /// nil means no city has been set yet.
    private(set) var city: CityCircle?

    private static let key = "city"

    private init() {
        city = Self.load()
    }

    /// Stores the circle as JSON in UserDefaults, then updates the screen.
    func save(_ newCity: CityCircle) {
        do {
            let data = try JSONEncoder().encode(newCity)
            UserDefaults.standard.set(data, forKey: Self.key)
            city = newCity
            let center = formatCoordinates(latitude: newCity.latitude, longitude: newCity.longitude)
            EventLog.shared.add(.location, "City: center \(center), radius \(newCity.radiusText)")
            CityMonitor.shared.watch(newCity)
        } catch {
            logger.error("Could not save city: \(error, privacy: .public)")
        }
    }

    private static func load() -> CityCircle? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(CityCircle.self, from: data)
        } catch {
            logger.error("Could not read saved city: \(error, privacy: .public)")
            return nil
        }
    }
}

extension CityCircle {
    /// "10.0 km" or "0.3 km".
    var radiusText: String {
        String(format: "%.1f km", radius / 1000)
    }
}
