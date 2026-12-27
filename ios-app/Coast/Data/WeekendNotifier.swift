import Foundation
import UserNotifications

enum WeekendNotifier {
    static let notifiedKey = "coast.weekend.notified.v1"

    static func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func sync(windows: [PlanningWindow], preferences: CoastPreferences, now: Date = Date()) async {
        guard preferences.weekendMode else {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            return
        }
        guard WeekendPlanner.isActive(now: now, start: preferences.weekendStart, timeZone: preferences.location.timeZone) else {
            return
        }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let weekend = WeekendPlanner.weekendWindows(windows, now: now, timeZone: preferences.location.timeZone)
        var notified = Set(UserDefaults.standard.stringArray(forKey: notifiedKey) ?? [])
        let center = UNUserNotificationCenter.current()

        for window in weekend {
            let id = WeekendPlanner.notificationID(for: window)
            if notified.contains(id) { continue }
            let content = UNMutableNotificationContent()
            content.title = "Coast/Field weekend"
            content.body = "\(window.spot.name): \(window.light.title) \(CoastFormat.clock(window.start, zone: window.spot.location.timeZone)) lines up with your rules."
            content.sound = .default
            let triggerDate = max(window.start.addingTimeInterval(-2 * 3600), now.addingTimeInterval(5))
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            try? await center.add(request)
            notified.insert(id)
        }
        UserDefaults.standard.set(Array(notified), forKey: notifiedKey)
    }
}
