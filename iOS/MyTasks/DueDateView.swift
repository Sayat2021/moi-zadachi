import SwiftUI

struct DueDateView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var dueDate: Date?
    @State private var customDate: Date
    @State private var reminderEnabled: Bool
    @State private var reminderDate: Date
    private let onApply: (Date?, Date?) -> Void

    init(due: Date?, reminder: Date?, startWithReminder: Bool,
         onApply: @escaping (Date?, Date?) -> Void) {
        _dueDate = State(initialValue: due)
        _customDate = State(initialValue: due ?? .now)
        _reminderEnabled = State(initialValue: reminder != nil || startWithReminder)
        let base = max(due ?? .now, .now)
        let evening = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: base) ?? base
        let nextHour = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        _reminderDate = State(initialValue: reminder ?? (evening > .now ? evening : nextHour))
        self.onApply = onApply
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Срок задачи") {
                    dayButton("Сегодня", value: .now)
                    dayButton("Завтра", value: Calendar.current.date(byAdding: .day, value: 1, to: .now))
                    dayButton("Без срока", value: nil)
                    Toggle("Выбрать дату", isOn: Binding(
                        get: { dueDate != nil },
                        set: { dueDate = $0 ? TaskRules.dueDay(customDate) : nil }
                    ))
                    if dueDate != nil {
                        DatePicker("Дата сдачи", selection: Binding(
                            get: { customDate },
                            set: { value in customDate = value; dueDate = TaskRules.dueDay(value) }
                        ), displayedComponents: .date)
                    }
                }
                Section {
                    Toggle("Напомнить о задаче", isOn: $reminderEnabled)
                    if reminderEnabled {
                        DatePicker("Дата", selection: $reminderDate, displayedComponents: .date)
                        DatePicker("Время", selection: $reminderDate, displayedComponents: .hourAndMinute)
                        if reminderDate <= .now {
                            Text("Время уже прошло. Задача сохранится без системного сигнала.")
                                .font(.footnote).foregroundStyle(Brand.late)
                        }
                    }
                } footer: {
                    Text("Срок сдачи и время напоминания независимы. Нажмите «Применить», затем сохраните задачу в форме.")
                }
            }
            .navigationTitle("Срок и время")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }.frame(minHeight: 44)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Применить") {
                        let start = Calendar.current.dateInterval(of: .minute, for: reminderDate)?.start ?? reminderDate
                        onApply(dueDate, reminderEnabled ? start : nil)
                        dismiss()
                    }.frame(minHeight: 44)
                }
            }
        }
    }

    private func dayButton(_ title: String, value: Date?) -> some View {
        let selected = value.map { day in
            dueDate.map { Calendar.current.isDate(day, inSameDayAs: $0) } ?? false
        } ?? (dueDate == nil)
        return Button {
            dueDate = value.map { TaskRules.dueDay($0) }
            if let value { customDate = value }
        } label: {
            HStack {
                Text(title).foregroundStyle(.primary)
                Spacer()
                if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
            }.frame(minHeight: 44).contentShape(Rectangle())
        }
        .accessibilityValue(selected ? "Выбрано" : "Не выбрано")
    }
}

