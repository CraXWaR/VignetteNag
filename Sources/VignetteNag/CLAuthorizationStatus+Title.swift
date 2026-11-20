import CoreLocation

extension CLAuthorizationStatus {
    /// The name shown on screen.
    var title: String {
        switch self {
        case .notDetermined: "Not asked yet"
        case .restricted: "Restricted"
        case .denied: "Denied"
        case .authorizedWhenInUse: "While Using"
        case .authorizedAlways: "Always"
        // Apple may add new cases later; this keeps the switch compiling.
        @unknown default: "Unknown"
        }
    }
}
