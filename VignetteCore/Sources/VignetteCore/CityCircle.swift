import Foundation

/// The home city: a circle around a center point.
public struct CityCircle: Codable, Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double
    /// In meters. `var`, so the slider can change it without a new center.
    public var radius: Double
    /// How precise the center fix was, in meters.
    public let centerAccuracy: Double

    public init(latitude: Double, longitude: Double, radius: Double, centerAccuracy: Double) {
        self.latitude = latitude
        self.longitude = longitude
        self.radius = radius
        self.centerAccuracy = centerAccuracy
    }

    /// Meters from the center to the point.
    public func distance(toLatitude lat: Double, longitude lon: Double) -> Double {
        VignetteCore.distance(fromLatitude: latitude, longitude: longitude, toLatitude: lat, longitude: lon)
    }

    /// True when the point is at most `radius` meters from the center (the edge counts as inside).
    public func contains(latitude lat: Double, longitude lon: Double) -> Bool {
        distance(toLatitude: lat, longitude: lon) <= radius
    }
}

/// Earth's mean radius in meters.
let earthRadius = 6_371_000.0

/// Straight-line distance over the Earth's surface in meters (haversine, Earth as a sphere).
public func distance(fromLatitude lat1: Double, longitude lon1: Double,
                     toLatitude lat2: Double, longitude lon2: Double) -> Double {
    let lat1Rad = lat1 * .pi / 180
    let lat2Rad = lat2 * .pi / 180
    let deltaLat = (lat2 - lat1) * .pi / 180
    let deltaLon = (lon2 - lon1) * .pi / 180

    let a = sin(deltaLat / 2) * sin(deltaLat / 2)
        + cos(lat1Rad) * cos(lat2Rad) * sin(deltaLon / 2) * sin(deltaLon / 2)
    let angle = 2 * atan2(sqrt(a), sqrt(1 - a))
    return earthRadius * angle
}

/// "42.69770, 23.32190", always with dots, whatever the phone's language.
public func formatCoordinates(latitude: Double, longitude: Double) -> String {
    String(format: "%.5f, %.5f", latitude, longitude)
}
