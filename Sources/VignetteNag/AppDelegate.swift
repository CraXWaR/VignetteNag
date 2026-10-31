import OSLog
import UIKit

private let logger = Logger(subsystem: "VignetteNag", category: "app")

/// Runs at every launch, including when iOS starts the app in the background with
/// no window. SwiftUI views don't appear then, so background setup belongs here.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        logger.info("App launched")
        return true
    }
}
