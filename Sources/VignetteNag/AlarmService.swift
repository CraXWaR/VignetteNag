import OSLog
import UserNotifications

private let logger = Logger(subsystem: "VignetteNag", category: "alarm")

/// Everything to do with local notifications: permission now, and later the alarm
/// burst and the expiry reminders.
@MainActor
final class AlarmService {
    static let shared = AlarmService()

    private let center = UNUserNotificationCenter.current()

    private init() {}

    /// Shows the iOS "Allow notifications?" popup the first time.
    @discardableResult
    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            logger.info("Notification permission: \(granted ? "allowed" : "denied", privacy: .public)")
            return granted
        } catch {
            logger.error("Could not ask for notification permission: \(error, privacy: .public)")
            return false
        }
    }

    /// Schedules one notification 5 seconds from now. Returns false if notifications
    /// aren't allowed or iOS refused it.
    func scheduleTestNotification() async -> Bool {
        guard await requestPermission() else { return false }

        // What the notification shows.
        let content = UNMutableNotificationContent()
        content.title = "Vignette Nag test"
        content.body = "If you see this on your Watch, notifications work."
        content.sound = .default

        // When it fires: once, 5 seconds from now.
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)

        // The identifier names this notification. Scheduling another with the same id
        // replaces it, so tapping the button twice still gives one notification.
        let request = UNNotificationRequest(identifier: "test", content: content, trigger: trigger)

        do {
            try await center.add(request)
            logger.info("Test notification scheduled in 5 s")
            return true
        } catch {
            logger.error("Could not schedule test notification: \(error, privacy: .public)")
            return false
        }
    }
}
