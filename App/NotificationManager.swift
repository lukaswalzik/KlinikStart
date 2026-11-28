import Foundation
import UserNotifications

// MARK: - Local Daily Study Reminder Manager (100% Offline, iOS 16+)

@MainActor
final class StudyReminderManager: ObservableObject {
    static let shared = StudyReminderManager()

    private static let identifier = "de.assistenzarztlernen.daily-reminder"
    private static let enabledKey = "reminder-enabled"
    private static let hourKey = "reminder-hour"
    private static let minuteKey = "reminder-minute"

    @Published var isEnabled: Bool
    @Published var reminderTime: Date
    @Published var statusNote: String? = nil

    private init() {
        let defaults = UserDefaults.standard
        let savedEnabled = defaults.bool(forKey: Self.enabledKey)
        let hour = defaults.object(forKey: Self.hourKey) as? Int ?? 19
        let minute = defaults.object(forKey: Self.minuteKey) as? Int ?? 30

        self.isEnabled = savedEnabled
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        self.reminderTime = Calendar.current.date(from: comps) ?? Date()
    }

    func setEnabled(_ enabled: Bool) async {
        let defaults = UserDefaults.standard
        let center = UNUserNotificationCenter.current()

        if !enabled {
            center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
            isEnabled = false
            defaults.set(false, forKey: Self.enabledKey)
            statusNote = "Tägliche Erinnerung deaktiviert."
            return
        }

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            if granted {
                isEnabled = true
                defaults.set(true, forKey: Self.enabledKey)
                await scheduleDailyNotification()
            } else {
                isEnabled = false
                defaults.set(false, forKey: Self.enabledKey)
                statusNote = "Mitteilungen sind in den iOS-Einstellungen deaktiviert. Bitte dort aktivieren."
            }
        } catch {
            isEnabled = false
            defaults.set(false, forKey: Self.enabledKey)
            statusNote = "Erinnerung konnte nicht aktiviert werden."
        }
    }

    func updateTime(_ newTime: Date) async {
        reminderTime = newTime
        let comps = Calendar.current.dateComponents([.hour, .minute], from: newTime)
        let defaults = UserDefaults.standard
        defaults.set(comps.hour ?? 19, forKey: Self.hourKey)
        defaults.set(comps.minute ?? 30, forKey: Self.minuteKey)

        if isEnabled {
            await scheduleDailyNotification()
        }
    }

    private func scheduleDailyNotification() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])

        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let hour = comps.hour ?? 19
        let minute = comps.minute ?? 30

        let content = UNMutableNotificationContent()
        content.title = "15 Min. Klinik-Refresher"
        content.body = "Deine fälligen Karteikarten, der Befund-Trainer und die nächste Lektion warten – halte deine Lernserie am Laufen!"
        content.sound = .default

        var triggerDate = DateComponents()
        triggerDate.hour = hour
        triggerDate.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: true)
        let request = UNNotificationRequest(identifier: Self.identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
            let formatted = String(format: "%02d:%02d", hour, minute)
            statusNote = "Tägliche Erinnerung um \(formatted) Uhr aktiv."
        } catch {
            statusNote = "Erinnerung konnte nicht geplant werden."
        }
    }
}
