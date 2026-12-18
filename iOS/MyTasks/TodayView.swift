import SwiftUI
import SwiftData
import Combine

private struct EditorRoute: Identifiable {
    let id = UUID()
    let task: PlannerTask?
}

private struct Notice: Identifiable {
    let id = UUID()
    let text: String
}

@MainActor
struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @Query(sort: \PlannerTask.createdAt, order: .reverse) private var tasks: [PlannerTask]
    @State private var now = Date.now
    @State private var tab: PlannerTab = .today
    @State private var path: [UUID] = []
    @State private var editor: EditorRoute?
    @State private var message: Notice?
    @State private var afterEditing: Notice?
    @State private var demoAction: Bool?
    @State private var movedID: UUID?
    @State private var focusTask: UUID?
    @State private var help = false
    private let tick = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack(path: $path) {
            list
                .navigationTitle(tab.rawValue)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: UUID.self) { id in
                    if let task = tasks.first(where: { $0.id == id }) {
                        TaskDetailView(task: task, edit: { editor = EditorRoute(task: task) },
                                       toggle: { toggle(task) }, remove: { remove(task) })
                    } else {
                        ContentUnavailableView("Запись не найдена", systemImage: "list.bullet")
                    }
                }
        }
        .sheet(item: $editor, onDismiss: finishEditing) { route in
            NewTaskView(task: route.task) { draft in
                try save(draft, editing: route.task)
            }
        }
        .sheet(isPresented: $help) { HelpView() }
        .alert(item: $message) { value in
            Alert(title: Text("Мои задачи"), message: Text(value.text), dismissButton: .default(Text("Понятно")))
        }
        .onReceive(tick) { now = $0 }
        .onChange(of: phase) { _, value in
            if value == .active { now = .now }
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        header
                        VStack(alignment: .leading, spacing: 23) {
                            movedBanner
                            let visibleSections = tab.sections.filter { !entries(for: $0).isEmpty }
                            if visibleSections.isEmpty {
                                empty
                            }
                            ForEach(visibleSections) { group in
                                section(group, entries: entries(for: group))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 22)
                    }
                    .frame(maxWidth: 680)
                }
                .onChange(of: tab) { _, _ in
                    if focusTask == nil { proxy.scrollTo("heading", anchor: .top) }
                }
                .onChange(of: focusTask) { _, id in
                    guard let id else { return }
                    DispatchQueue.main.async {
                        proxy.scrollTo(id, anchor: .center)
                        focusTask = nil
                    }
                }
            }
            Divider()
            TabStrip(selection: $tab)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 9) {
                Image("AppMark")
                    .resizable().scaledToFit().frame(width: 31, height: 31)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                    .accessibilityHidden(true)
                Text("Мои задачи").font(.headline)
                Spacer(minLength: 2)
                Menu {
                    Button("Как пользоваться", systemImage: "questionmark.circle") { help = true }
                    Button("Восстановить примеры", systemImage: "arrow.counterclockwise") { demoAction = true }
                    if tasks.contains(where: { $0.isExample }) {
                        Button("Убрать примеры", systemImage: "trash", role: .destructive) { demoAction = false }
                    }
                } label: {
                    Image(systemName: "ellipsis").font(.title3.bold())
                        .foregroundStyle(Color.primary).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Меню")
                .confirmationDialog(demoAction == true ? "Восстановить примеры?" : "Убрать примеры?",
                    isPresented: Binding(get: { demoAction != nil },
                                        set: { if !$0 { demoAction = nil } }), titleVisibility: .visible) {
                    let reset = demoAction == true
                    Button(reset ? "Восстановить" : "Убрать", role: .destructive) {
                        updateExamples(restore: reset)
                    }
                    Button("Отмена", role: .cancel) { }
                } message: {
                    Text("Изменятся только демонстрационные дела. Задачи, которые вы добавили сами, останутся.")
                }
                if tab != .completed {
                    Button { editor = EditorRoute(task: nil) } label: {
                        Image(systemName: "plus").font(.title2.bold())
                            .foregroundStyle(.white).frame(width: 46, height: 46)
                            .background(Brand.action, in: Circle())
                    }
                    .accessibilityLabel("Новая задача")
                    .accessibilityIdentifier("addTask")
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack {
                    titleBlock.fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 4)
                    Image("Notebook").resizable().scaledToFit().frame(width: 122)
                        .accessibilityHidden(true)
                }
                titleBlock
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12).padding(.bottom, 21)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.paper, in: UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28))
        .id("heading")
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(TaskRules.dayTitle(now)).font(.subheadline).foregroundStyle(.secondary)
            Text(tab.rawValue).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Text(tab == .today ? "Срок — сегодня или раньше" : tab == .all ? "Все активные дела" : "История завершённых дел")
                .font(.subheadline).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var movedBanner: some View {
        if tab == .today, let id = movedID, let task = tasks.first(where: { $0.id == id }),
           task.group(now: now) == .future, let due = task.dueDate {
            VStack(alignment: .leading, spacing: 3) {
                Text("Задача «\(task.title)» перенесена на \(TaskRules.pairedDate(due)).")
                    .font(.subheadline)
                Button("Открыть «Все задачи»") {
                    tab = .all
                    movedID = nil
                    focusTask = id
                }
                .font(.body.weight(.semibold)).frame(minHeight: 44)
            }
            .padding(.horizontal, 15).padding(.top, 13).padding(.bottom, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.paper, in: RoundedRectangle(cornerRadius: 15))
        }
    }

    private func entries(for group: TaskGroup) -> [PlannerTask] {
        tasks.filter { $0.group(now: now) == group }.sorted { a, b in
            if group == .completed {
                return (a.completedAt ?? .distantPast) > (b.completedAt ?? .distantPast)
            }
            let left = a.dueDate ?? .distantFuture
            let right = b.dueDate ?? .distantFuture
            return left == right ? a.createdAt > b.createdAt : left < right
        }
    }

    private func section(_ group: TaskGroup, entries: [PlannerTask]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 9) {
                Text(group.rawValue).font(.title3.bold())
                Text(String(entries.count)).font(.caption.bold()).padding(.vertical, 4).padding(.horizontal, 7)
                    .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
            }
            .foregroundStyle(group == .overdue ? Brand.late : Color.primary)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(entries, id: \.id) { task in
                if entries.first?.id != task.id { Divider().padding(.leading, 40) }
                TaskListRow(task: task, group: group, now: now, toggle: { toggle(task) },
                            open: { path.append(task.id) })
                    .id(task.id)
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 13) {
            Image(systemName: tab.icon).font(.largeTitle).foregroundStyle(Brand.accent)
                .accessibilityHidden(true)
            Text(tab == .completed ? "Пока нет выполненных задач" : tab == .all ? "Нет активных задач" : "На сегодня всё!")
                .font(.title2.bold())
            if tab == .completed {
                Button("Открыть все задачи") { tab = .all }.frame(minHeight: 44)
            } else {
                Button("Добавить задачу") { editor = EditorRoute(task: nil) }.frame(minHeight: 44)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 42)
    }

    private func save(_ draft: TaskDraft, editing old: PlannerTask?) throws {
        let previous = old?.dueDate
        let result = try Persistence.save(draft, editing: old, in: context)
        now = .now
        path.removeAll()
        let group = result.group(now: now)
        if old != nil && group == .future && previous != result.dueDate { movedID = result.id }
        tab = group.destination
        focusTask = result.id
        ReminderCenter.shared.replace(id: result.id, time: result.reminderAt) { info in
            let notice = Notice(text: info)
            if editor == nil { message = notice } else { afterEditing = notice }
        }
    }

    private func finishEditing() {
        if let pending = afterEditing { message = pending; afterEditing = nil }
    }

    private func toggle(_ task: PlannerTask) {
        do {
            try Persistence.toggle(task, in: context)
            ReminderCenter.shared.cancel(id: task.id)
            now = .now
            path.removeAll()
            if movedID == task.id { movedID = nil }
            tab = task.group(now: now).destination
            focusTask = task.id
        } catch { reportFailure() }
    }

    private func remove(_ task: PlannerTask) {
        let key = task.id
        do {
            path.removeAll()
            try Persistence.remove(task, in: context)
            ReminderCenter.shared.cancel(id: key)
        } catch { reportFailure() }
    }

    private func updateExamples(restore: Bool) {
        do {
            let ids = try Persistence.replaceExamples(in: context, restore: restore)
            for id in ids { ReminderCenter.shared.cancel(id: id) }
            movedID = nil
            now = .now
            tab = .today
        } catch { reportFailure() }
    }

    private func reportFailure() {
        message = Notice(text: "Не удалось сохранить изменения. Проверьте свободное место и попробуйте ещё раз.")
    }
}

