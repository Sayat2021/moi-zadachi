import SwiftUI

struct NewTaskView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: TaskDraft
    @FocusState private var editingName: Bool
    @State private var showDates = false
    @State private var startWithReminder = false
    @State private var confirmDiscard = false
    @State private var showError = false
    @State private var saving = false
    private let original: TaskDraft
    private let editing: Bool
    private let onSave: (TaskDraft) throws -> Void

    init(task: PlannerTask?, onSave: @escaping (TaskDraft) throws -> Void) {
        let value = TaskDraft(task: task)
        original = value
        _draft = State(initialValue: value)
        editing = task != nil
        self.onSave = onSave
    }

    private var changed: Bool {
        draft.title != original.title || draft.dueDate != original.dueDate ||
        draft.reminderAt != original.reminderAt
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Например, сдать эссе", text: $draft.title, axis: .vertical)
                        .lineLimit(1...8).focused($editingName)
                        .frame(minHeight: 48)
                        .accessibilityLabel("Название задачи")
                        .onChange(of: draft.title) { _, name in
                            if name.count > 240 { draft.title = String(name.prefix(240)) }
                        }
                } header: {
                    Text("Название")
                } footer: {
                    Text(draft.canSave ? "Срок и напоминание можно добавить позже." : "Введите название, чтобы сохранить задачу.")
                }
                Section {
                    parameter("calendar", title: "Срок",
                              value: draft.dueDate.map { TaskRules.dateText($0, pattern: "d MMMM yyyy") } ?? "Не задан",
                              reminder: false)
                    parameter("bell", title: "Напоминание",
                              value: draft.reminderAt.map { TaskRules.dateText($0, pattern: "d MMMM yyyy, HH:mm") } ?? "Без напоминания",
                              reminder: true)
                } footer: {
                    if changed { Text("Изменения ещё не сохранены. Нажмите «Сохранить» вверху.") }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle(editing ? "Изменить" : "Новая задача")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Назад") {
                        if changed { confirmDiscard = true } else { dismiss() }
                    }.frame(minHeight: 44)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить", action: save)
                        .frame(minHeight: 44)
                        .disabled(!draft.canSave || saving)
                }
            }
            .sheet(isPresented: $showDates) {
                DueDateView(due: draft.dueDate, reminder: draft.reminderAt, startWithReminder: startWithReminder) { date, time in
                    draft.dueDate = date
                    draft.reminderAt = time
                }
            }
            .confirmationDialog("Выйти без сохранения?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Выйти без сохранения", role: .destructive) { dismiss() }
                Button("Продолжить ввод", role: .cancel) { }
            }
            .alert("Сохранение не удалось", isPresented: $showError) {
                Button("Понятно", role: .cancel) { }
            } message: {
                Text("Проверьте свободное место и попробуйте ещё раз. Черновик остался в форме.")
            }
            .onAppear { if !editing { editingName = true } }
        }
        .interactiveDismissDisabled(changed)
    }

    private func save() {
        guard draft.canSave && !saving else { return }
        saving = true
        do {
            try onSave(draft)
            dismiss()
        } catch {
            saving = false
            showError = true
        }
    }

    private func parameter(_ symbol: String, title: String, value: String, reminder: Bool) -> some View {
        Button {
            editingName = false
            startWithReminder = reminder
            showDates = true
        } label: {
            TaskValueRow(icon: symbol, title: title, value: value, editable: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value))
        .accessibilityHint("Открывает выбор срока и напоминания")
    }
}

