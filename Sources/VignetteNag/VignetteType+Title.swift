import VignetteCore

extension VignetteType {
    /// The name shown on screen.
    var title: String {
        switch self {
        case .weekend: "Weekend"
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        case .quarterly: "Quarterly"
        case .annual: "Annual"
        }
    }
}
