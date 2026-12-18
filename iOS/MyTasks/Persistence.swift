import Foundation
import SwiftData

enum TaskError: Error { case emptyTitle }

@MainActor
enum Persistence {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([PlannerTask.self, SeedState.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory,
                                        cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [config])
    }

    static func seedIfNeeded(in context: ModelContext) throws {
        let key = "samples-v1"
        let descriptor = FetchDescriptor<SeedState>(predicate: #Predicate { seed in seed.key == key })
        guard try context.fetchCount(descriptor) == 0 else { return }
        if try context.fetchCount(FetchDescriptor<PlannerTask>()) == 0 {
            for entry in PlannerTask.samples() { context.insert(entry) }
        }
        context.insert(SeedState(key: key))
        try commit(context)
    }

    @discardableResult
    static func save(_ draft: TaskDraft, editing target: PlannerTask?,
                     in context: ModelContext) throws -> PlannerTask {
        guard draft.canSave else { throw TaskError.emptyTitle }
        let task = target ?? PlannerTask(title: draft.cleanTitle)
        task.title = draft.cleanTitle
        task.dueDate = draft.dueDate.map { TaskRules.dueDay($0) }
        task.reminderAt = draft.reminderAt
        if target == nil { context.insert(task) }
        try commit(context)
        return task
    }

    static func toggle(_ task: PlannerTask, in context: ModelContext, now: Date = .now) throws {
        task.isCompleted.toggle()
        task.completedAt = task.isCompleted ? now : nil
        if !task.isCompleted { task.reminderAt = nil }
        try commit(context)
    }

    static func remove(_ task: PlannerTask, in context: ModelContext) throws {
        context.delete(task)
        try commit(context)
    }

    static func replaceExamples(in context: ModelContext, restore: Bool) throws -> [UUID] {
        let all = try context.fetch(FetchDescriptor<PlannerTask>())
        let old = all.filter(\.isExample)
        let removed = old.map(\.id)
        for entry in old { context.delete(entry) }
        if restore {
            for entry in PlannerTask.samples() { context.insert(entry) }
        }
        try commit(context)
        return removed
    }

    private static func commit(_ context: ModelContext) throws {
        do { try context.save() }
        catch {
            context.rollback()
            throw error
        }
    }
}

