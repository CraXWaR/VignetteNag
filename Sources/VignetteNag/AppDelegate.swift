import UIKit

/// Runs at every launch, including when iOS starts the app in the background with
/// no window. SwiftUI views don't appear then, so background setup belongs here.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // .background means iOS started us with no screen (e.g. for a location event).
        var message = application.applicationState == .background
            ? "Launched in the background"
            : "Launched"
        if launchOptions?[.location] != nil { message += " for a location event" }
        EventLog.shared.add(.app, message)

        AlarmService.shared.setUp()
        LocationService.shared.setUp()
        CityMonitor.shared.start()
        Task {
            await AlarmService.shared.scheduleReminders(for: VignetteStore.shared.vignette)
        }
        return true
    }
}
