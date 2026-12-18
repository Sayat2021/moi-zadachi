import Foundation

enum PlannerTab: String, CaseIterable, Identifiable {
    case today = "Сегодня"
    case all = "Все задачи"
    case completed = "Выполненные"

    var id: Self { self }
    var icon: String {
        switch self {
        case .today: return "calendar"
        case .all: return "list.bullet"
        case .completed: return "checkmark.circle"
        }
    }
    var sections: [TaskGroup] {
        switch self {
        case .today: return [.overdue, .today]
        case .all: return [.overdue, .today, .future, .undated]
        case .completed: return [.completed]
        }
    }
}

enum TaskGroup: String, Identifiable {
    case overdue = "Просроченные"
    case today = "Срок сегодня"
    case future = "Предстоящие"
    case undated = "Без срока"
    case completed = "Завершённые дела"

    var id: Self { self }
    var destination: PlannerTab {
        switch self {
        case .overdue, .today: return .today
        case .future, .undated: return .all
        case .completed: return .completed
        }
    }
}

enum TaskRules {
    static func clean(_ title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func group(due: Date?, completed: Bool, now: Date = .now,
                      calendar: Calendar = .current) -> TaskGroup {
        if completed { return .completed }
        guard let due else { return .undated }
        switch calendar.compare(due, to: now, toGranularity: .day) {
        case .orderedAscending: return .overdue
        case .orderedSame: return .today
        case .orderedDescending: return .future
        }
    }

    static func dueDay(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    static func dateText(_ date: Date, pattern: String = "d MMMM") -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.timeZone = .current
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func pairedDate(_ date: Date, now: Date = .now) -> String {
        let sameYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        return dateText(date, pattern: sameYear ? "d MMMM" : "d MMMM yyyy")
    }

    static func dayTitle(_ date: Date) -> String {
        let formatted = dateText(date, pattern: "EEEE, d MMMM")
        return formatted.prefix(1).uppercased() + String(formatted.dropFirst())
    }
}

