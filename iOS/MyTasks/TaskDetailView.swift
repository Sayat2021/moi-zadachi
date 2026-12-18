import SwiftUI

struct TaskDetailView: View {
    let task: PlannerTask
    let edit: () -> Void
    let toggle: () -> Void
    let remove: () -> Void
    @State private var confirmDeletion = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(task.title)
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                let late = task.group(now: .now) == .overdue
                Label(task.isCompleted ? "Выполнено" : (late ? "Просрочено" : "К выполнению"),
                      systemImage: task.isCompleted ? "checkmark.circle" : "clock")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(task.isCompleted ? Brand.finished : (late ? Brand.late : Brand.accent))
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
                VStack(spacing: 11) {
                    TaskValueRow(icon: "calendar", title: "Срок",
                                 value: task.dueDate.map { TaskRules.dateText($0, pattern: "d MMMM yyyy") } ?? "Без срока")
                    Divider()
                    TaskValueRow(icon: "bell", title: "Напоминание",
                                 value: task.reminderAt.map { TaskRules.dateText($0, pattern: "d MMMM yyyy, HH:mm") } ?? "Без напоминания")
                    if let finished = task.completedAt {
                        Divider()
                        TaskValueRow(icon: "checkmark.circle", title: "Выполнено",
                                     value: TaskRules.dateText(finished, pattern: "d MMMM yyyy, HH:mm"))
                    }
                }
                .padding(15)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color(uiColor: .separator), lineWidth: 0.65))

                if task.isExample {
                    Text("Это пример. В нём время указано для показа. Уведомление будет запланировано только после сохранения с будущим временем.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Button(action: toggle) {
                    Label(task.isCompleted ? "Вернуть в работу" : "Отметить выполненной",
                          systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark")
                }
                .buttonStyle(PrimaryAction())

                Button(role: .destructive) {
                    confirmDeletion = true
                } label: {
                    Label("Удалить задачу", systemImage: "trash")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .confirmationDialog("Удалить задачу?", isPresented: $confirmDeletion, titleVisibility: .visible) {
                    Button("Удалить", role: .destructive, action: remove)
                    Button("Отмена", role: .cancel) { }
                } message: {
                    Text("Задача и её напоминание будут удалены.")
                }
            }
            .padding(22)
            .frame(maxWidth: 680, alignment: .leading)
        }
        .navigationTitle("Задача")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            if !task.isCompleted {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Изменить", action: edit).frame(minHeight: 44)
                }
            }
        }
    }
}

