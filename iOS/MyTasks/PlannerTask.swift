import Foundation
import SwiftData

@Model
final class PlannerTask {
    @Attribute(.unique) var id: UUID
    var title: String
    var dueDate: Date?
    var reminderAt: Date?
    var isCompleted: Bool
    var completedAt: Date?
    var createdAt: Date
    var isExample: Bool = false

    init(title: String, dueDate: Date? = nil, reminderAt: Date? = nil,
         id: UUID = UUID(), createdAt: Date = .now, completedAt: Date? = nil,
         isExample: Bool = false) {
        self.id = id
        self.title = title
        self.dueDate = dueDate
        self.reminderAt = reminderAt
        self.isCompleted = completedAt != nil
        self.completedAt = completedAt
        self.createdAt = createdAt
        self.isExample = isExample
    }

    func group(now: Date, calendar: Calendar = .current) -> TaskGroup {
        TaskRules.group(due: dueDate, completed: isCompleted, now: now, calendar: calendar)
    }

    static func samples(now: Date = .now, calendar: Calendar = .current) -> [PlannerTask] {
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        func at(_ hour: Int, _ minute: Int = 0) -> Date? {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today)
        }
        let items = [
            PlannerTask(title: "Сдать лабораторную", dueDate: yesterday),
            PlannerTask(title: "Повторить тему по Swift", dueDate: today, reminderAt: at(18)),
            PlannerTask(title: "Подготовить слайды", dueDate: today),
            PlannerTask(title: "Забрать книги из библиотеки", dueDate: today, reminderAt: at(16, 30)),
            PlannerTask(title: "Семинарға дайындалу", dueDate: tomorrow),
            PlannerTask(title: "Прочитать главу 4"),
            PlannerTask(title: "Отправить макет", dueDate: yesterday, completedAt: yesterday)
        ]
        for (index, task) in items.enumerated() {
            task.createdAt = yesterday.addingTimeInterval(-Double(index))
            task.isExample = true
        }
        return items
    }
}

@Model
final class SeedState {
    @Attribute(.unique) var key: String
    var seededAt: Date

    init(key: String = "samples-v1", seededAt: Date = .now) {
        self.key = key
        self.seededAt = seededAt
    }
}

// Values in the editor are independent of the live SwiftData objects.
struct TaskDraft {
    var title: String
    var dueDate: Date?
    var reminderAt: Date?
    var cleanTitle: String { TaskRules.clean(title) }
    var canSave: Bool { !cleanTitle.isEmpty }

    init(task: PlannerTask? = nil) {
        title = task?.title ?? ""
        dueDate = task?.dueDate
        reminderAt = task?.reminderAt
    }
}

