import SwiftUI

struct TaskListRow: View {
    let task: PlannerTask
    let group: TaskGroup
    let now: Date
    let toggle: () -> Void
    let open: () -> Void

    private var color: Color {
        if group == .completed { return Brand.finished }
        return group == .overdue ? Brand.late : .secondary
    }

    private var dateLabel: String {
        if let finished = task.completedAt, task.isCompleted {
            return "Выполнено · " + TaskRules.pairedDate(finished, now: now)
        }
        guard let date = task.dueDate else { return "Без срока" }
        return (group == .overdue ? "Просрочено · " : "") + TaskRules.pairedDate(date, now: now)
    }

    private func reminderLabel(_ date: Date) -> String {
        if let due = task.dueDate, Calendar.current.isDate(date, inSameDayAs: due) {
            return TaskRules.dateText(date, pattern: "HH:mm")
        }
        return TaskRules.pairedDate(date, now: now) + ", " + TaskRules.dateText(date, pattern: "HH:mm")
    }

    var body: some View {
        HStack(alignment: .top, spacing: 1) {
            Button(action: toggle) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2).foregroundStyle(color)
                    .frame(width: 44, height: 50)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text((task.isCompleted ? "Вернуть в работу. " : "Выполнить. ") + task.title))
            .padding(.leading, -9)

            Button(action: open) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(task.title).font(.body.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 11) { metadata }.fixedSize(horizontal: true, vertical: false)
                            VStack(alignment: .leading, spacing: 5) { metadata }
                        }
                        .font(.subheadline)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Открывает карточку задачи")
        }
    }

    @ViewBuilder
    private var metadata: some View {
        Text(dateLabel).foregroundStyle(color)
        if let reminder = task.reminderAt, !task.isCompleted {
            Label(reminderLabel(reminder), systemImage: "bell")
                .foregroundStyle(Brand.accent)
                .accessibilityLabel(Text("Напоминание " + reminderLabel(reminder)))
        }
    }
}

struct TabStrip: View {
    @Binding var selection: PlannerTab
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        HStack(alignment: .top, spacing: 2) {
            ForEach(PlannerTab.allCases) { tab in
                let active = selection == tab
                Button { selection = tab } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 21, weight: active ? .bold : .regular))
                            .frame(width: 48, height: 29)
                            .background(active ? Brand.paper : Color.clear, in: Capsule())
                        Text(tab.rawValue)
                            .font(.caption.weight(active ? .bold : .regular))
                            .minimumScaleFactor(0.82)
                            .lineLimit(size.isAccessibilitySize ? 3 : 2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .contentShape(Rectangle())
                    .foregroundStyle(active ? Brand.accent : Color.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityValue(active ? "Выбрано" : "")
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 7)
    }
}

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Первое задание") {
                    Text("Нажмите «+» и напишите, что нужно сделать. Названия уже достаточно.")
                    Text("Задайте срок и отдельное время напоминания. Нажмите «Применить», затем «Сохранить».")
                }
                Section("Куда попала запись") {
                    Text("«Сегодня» показывает дела со сроком на сегодня и просроченные.")
                    Text("Во «Всех задачах» находятся все активные дела, в том числе будущие и без даты.")
                    Text("Нажмите на кружок рядом с делом или завершите его в карточке. История хранится во «Выполненных». При возврате в работу напоминание задаётся заново.")
                }
                Section("Хранение и сигналы") {
                    Text("Дела сохраняются на этом устройстве. Синхронизации нет.")
                    Text("Демонстрационные примеры не создают уведомлений при первом запуске. Уведомление планируется после сохранения будущего времени с разрешения пользователя.")
                }
            }
            .navigationTitle("Как пользоваться")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } }
            }
        }
    }
}

