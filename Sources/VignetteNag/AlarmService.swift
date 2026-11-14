import OSLog
import UserNotifications

private let logger = Logger(subsystem: "VignetteNag", category: "alarm")

/// Everything to do with local notifications: permission now, and later the alarm
/// burst and the expiry reminders.
/// It's an NSObject because Apple's delegate protocols require one.
@MainActor
final class AlarmService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AlarmService()

    /// The notification type that shows the Got it button.
    static let alarmCategory = "VIGNETTE_ALARM"
    static let gotItAction = "GOT_IT"

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
    }

    /// Called at every launch from AppDelegate, so a Got it tap is heard even when
    /// iOS starts the app in the background just to deliver it.
    func setUp() {
        center.delegate = self

        // No options: Got it runs in the background without opening the app.
        let gotIt = UNNotificationAction(identifier: Self.gotItAction, title: "Got it", options: [])
        // .customDismissAction: iOS also tells us when an alarm is closed (X or swipe),
        // so it can be logged. Closing still doesn't stop the burst.
        let alarm = UNNotificationCategory(
            identifier: Self.alarmCategory,
            actions: [gotIt],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        center.setNotificationCategories([alarm])
        logger.info("Notification delegate and Got it button set up")
    }

    /// Shows the iOS "Allow notifications?" popup the first time.
    @discardableResult
    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            logger.info("Notification permission: \(granted ? "allowed" : "denied", privacy: .public)")
            // Only "denied" goes in the event log: it's the one that explains a silent alarm.
            if !granted { EventLog.shared.add(.alarm, "Notifications are not allowed, the alarm can't sound") }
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
        content.categoryIdentifier = Self.alarmCategory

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

    // MARK: - The alarm burst

    private static let burstCount = 40
    private static let burstInterval: TimeInterval = 15
    /// "burst-0" … "burst-39". Fixed ids, so starting again replaces a running burst.
    private static let burstIDs = (0..<burstCount).map { "burst-\($0)" }

    /// Schedules 40 alarms, 15 s apart. Returns false if notifications aren't allowed
    /// or iOS refused one.
    @discardableResult
    func startBurst() async -> Bool {
        guard await requestPermission() else { return false }

        let content = UNMutableNotificationContent()
        content.title = "STOP NOW! NO VIGNETTE!"
        content.body = "You left the city without a valid vignette. Tap Got it to stop."
        content.sound = .default
        content.categoryIdentifier = Self.alarmCategory
        // Puts all burst notifications in one stack on the lock screen.
        content.threadIdentifier = "burst"

        for (index, id) in Self.burstIDs.enumerated() {
            // iOS doesn't allow a 0 s delay, so the first fires after 1 s.
            let delay = 1 + Double(index) * Self.burstInterval
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
            let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            do {
                try await center.add(request)
            } catch {
                EventLog.shared.add(.alarm, "Could not schedule \(id): \(error)")
                return false
            }
        }
        EventLog.shared.add(.alarm, "Burst started: \(Self.burstCount) alarms, \(Int(Self.burstInterval)) s apart")
        return true
    }

    /// Cancels the alarms still to come and clears the ones already on the lock screen.
    func stopBurst() {
        center.removePendingNotificationRequests(withIdentifiers: Self.burstIDs)
        center.removeDeliveredNotifications(withIdentifiers: Self.burstIDs)
        EventLog.shared.add(.alarm, "Burst stopped")
    }

    /// A one-line summary of the notifications still waiting to fire.
    func pendingSummary() async -> String {
        let ids = await center.pendingNotificationRequests().map(\.identifier)
        guard !ids.isEmpty else { return "No pending notifications" }
        // 40 burst ids would be unreadable, so they're counted instead of listed.
        let burstCount = ids.filter { $0.hasPrefix("burst-") }.count
        var parts = ids.filter { !$0.hasPrefix("burst-") }.sorted()
        if burstCount > 0 { parts.insert("\(burstCount) burst alarms", at: 0) }
        return "Pending: \(parts.joined(separator: ", "))"
    }

    /// "burst-3" → "burst (4)": counted from 1 for people. Other ids stay as they are.
    private func displayName(for id: String) -> String {
        guard id.hasPrefix("burst-"), let index = Int(id.dropFirst("burst-".count)) else { return id }
        return "burst (\(index + 1))"
    }

    // MARK: - Delegate: iOS calls these

    /// A notification arrives while the app is open: show it anyway.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    /// You tapped Got it, or tapped the notification itself.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        // Copy out plain strings here: they're safe to send to the main actor.
        let action = response.actionIdentifier
        let id = response.notification.request.identifier
        await handleResponse(action: action, notificationID: id)
    }

    private func handleResponse(action: String, notificationID: String) {
        switch action {
        case Self.gotItAction:
            EventLog.shared.add(.alarm, "Got it tapped on \(displayName(for: notificationID))")
            stopBurst()
        case UNNotificationDefaultActionIdentifier where notificationID.hasPrefix("burst-"):
            EventLog.shared.add(.alarm, "App opened from alarm \(displayName(for: notificationID))")
            stopBurst()
        case UNNotificationDefaultActionIdentifier:
            logger.info("App opened from \(notificationID, privacy: .public)")
        case UNNotificationDismissActionIdentifier:
            EventLog.shared.add(.alarm, "Closed \(displayName(for: notificationID)) without Got it")
        default:
            logger.info("Other response \(action, privacy: .public) on \(notificationID, privacy: .public)")
        }
    }
}
