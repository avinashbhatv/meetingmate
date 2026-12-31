import Foundation
import AppKit
import UserNotifications

// MARK: - Notifier ("starting in 1 minute" reminders; clicking opens the call)

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifier()
    /// `swift run` has no bundle, and UNUserNotificationCenter crashes without one.
    private var available: Bool { Bundle.main.bundleIdentifier != nil }

    func setUp() {
        guard available else { return }
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() {
        guard available else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Replace all pending reminders with ones for the given meetings.
    func schedule(_ meetings: [Meeting], enabled: Bool, now: Date = Date()) {
        guard available else { return }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard enabled else { return }

        for m in meetings where !m.isAllDay && m.start.timeIntervalSince(now) > 61 {
            let content = UNMutableNotificationContent()
            content.title = m.title
            content.body = m.link != nil ? "Starts in 1 minute — click to join \(m.link!.service.rawValue)" : "Starts in 1 minute"
            content.sound = .default
            if let url = m.link?.url { content.userInfo = ["url": url.absoluteString] }
            let fire = m.start.timeIntervalSince(now) - 60
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fire, repeats: false)
            center.add(UNNotificationRequest(identifier: m.id, content: content, trigger: trigger))
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if let s = response.notification.request.content.userInfo["url"] as? String, let url = URL(string: s) {
            NSWorkspace.shared.open(url)
        }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
