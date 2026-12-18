import Foundation
import UserNotifications

/// All notifications are local. Only future, explicitly saved times reach the system.
@MainActor
final class ReminderCenter {
    static let shared = ReminderCenter()
    private let center = UNUserNotificationCenter.current()
    private var revisions: [UUID: UUID] = [:]

    func cancel(id: UUID) {
        revisions.removeValue(forKey: id)
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
        center.removeDeliveredNotifications(withIdentifiers: [id.uuidString])
    }

    func replace(id: UUID, time: Date?, notify: @escaping @MainActor (String) -> Void) {
        cancel(id: id)
        guard let time else { return }
        guard time > .now else {
            notify("Задача сохранена. Выбранное время уже прошло, поэтому сигнал не запланирован.")
            return
        }
        let revision = UUID()
        revisions[id] = revision
        Task { @MainActor in
            do {
                let settings = await center.notificationSettings()
                guard revisions[id] == revision else { return }
                let allowed: Bool
                switch settings.authorizationStatus {
                case .notDetermined:
                    allowed = try await center.requestAuthorization(options: [.alert, .sound])
                case .authorized, .provisional, .ephemeral:
                    allowed = true
                default:
                    allowed = false
                }
                guard revisions[id] == revision else { return }
                guard allowed else {
                    notify("Задача и время сохранены. Чтобы получать сигналы, разрешите уведомления в настройках iPhone и заново сохраните задачу.")
                    return
                }
                let content = UNMutableNotificationContent()
                content.title = "Мои задачи"
                content.body = "Пора вернуться к запланированному делу."
                content.sound = .default
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: time)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                guard let next = trigger.nextTriggerDate(), next > .now else {
                    notify("Время напоминания уже прошло. Задача сохранена.")
                    return
                }
                let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
                try await center.add(request)
                if revisions[id] == nil {
                    center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
                }
            } catch {
                guard revisions[id] == revision else { return }
                notify("Задача сохранена. Не удалось запланировать уведомление. Проверьте настройки и повторите сохранение.")
            }
        }
    }
}

