import XCTest
import Foundation
import SwiftData
@testable import MyTasks

final class MyTasksTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 18_000)!
        return calendar
    }

    private func date(day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: day, hour: hour, minute: minute))!
    }

    func testCalendarDayNotInstant() {
        let now = date(day: 26, hour: 21)
        XCTAssertEqual(TaskRules.group(due: date(day: 26), completed: false, now: now, calendar: calendar), .today)
        XCTAssertEqual(TaskRules.group(due: date(day: 25, hour: 23), completed: false, now: now, calendar: calendar), .overdue)
        XCTAssertEqual(TaskRules.group(due: date(day: 27), completed: false, now: now, calendar: calendar), .future)
        XCTAssertEqual(TaskRules.group(due: nil, completed: false, now: now, calendar: calendar), .undated)
        XCTAssertEqual(TaskRules.group(due: date(day: 25), completed: true, now: now, calendar: calendar), .completed)
    }

    func testTabMembership() {
        XCTAssertEqual(PlannerTab.today.sections, [.overdue, .today])
        XCTAssertEqual(PlannerTab.all.sections, [.overdue, .today, .future, .undated])
        XCTAssertEqual(PlannerTab.completed.sections, [.completed])
        XCTAssertEqual(TaskGroup.undated.destination, .all)
        XCTAssertEqual(TaskGroup.future.destination, .all)
    }

    func testTitleAndUnicode() {
        XCTAssertEqual(TaskRules.clean(" \n\t "), "")
        XCTAssertEqual(TaskRules.clean("  Семинарға дайындалу \n"), "Семинарға дайындалу")
    }

    @MainActor
    func testEmptyInputDoesNotInsert() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        var draft = TaskDraft()
        draft.title = "  \n "
        XCTAssertThrowsError(try Persistence.save(draft, editing: nil, in: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PlannerTask>()), 0)
    }

    @MainActor
    func testSeedRunsOnceAndExamplesDoNotEraseUserData() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        try Persistence.seedIfNeeded(in: context)
        let original = try context.fetchCount(FetchDescriptor<PlannerTask>())
        XCTAssertEqual(original, 7)
        try Persistence.seedIfNeeded(in: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PlannerTask>()), original)
        var draft = TaskDraft()
        draft.title = "Моё задание"
        let item = try Persistence.save(draft, editing: nil, in: context)
        let id = item.id
        let removed = try Persistence.replaceExamples(in: context, restore: false)
        XCTAssertEqual(removed.count, original)
        try Persistence.seedIfNeeded(in: context)
        let tasks = try context.fetch(FetchDescriptor<PlannerTask>())
        XCTAssertEqual(tasks.map(\.id), [id])
        _ = try Persistence.replaceExamples(in: context, restore: true)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PlannerTask>()), original + 1)
    }

    @MainActor
    func testMoveKeepsIdentityAndTime() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        var draft = TaskDraft()
        draft.title = " Сдать эссе "
        draft.dueDate = date(day: 26, hour: 12)
        draft.reminderAt = date(day: 26, hour: 18)
        let task = try Persistence.save(draft, editing: nil, in: context)
        let id = task.id
        var edit = TaskDraft(task: task)
        edit.dueDate = date(day: 28, hour: 12)
        XCTAssertNotEqual(task.dueDate, edit.dueDate)
        try Persistence.save(edit, editing: task, in: context)
        let otherContext = ModelContext(container)
        let loaded = try otherContext.fetch(FetchDescriptor<PlannerTask>())
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.id, id)
        XCTAssertEqual(loaded.first?.title, "Сдать эссе")
        XCTAssertEqual(loaded.first?.reminderAt, date(day: 26, hour: 18))
        XCTAssertEqual(loaded.first?.dueDate, TaskRules.dueDay(date(day: 28, hour: 12)))
    }

    @MainActor
    func testCompleteReopenAndDelete() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        var draft = TaskDraft()
        draft.title = "Отправить макет"
        draft.reminderAt = date(day: 26, hour: 18)
        let task = try Persistence.save(draft, editing: nil, in: context)
        try Persistence.toggle(task, in: context, now: date(day: 26, hour: 13))
        XCTAssertEqual(task.group(now: .now), .completed)
        XCTAssertEqual(task.completedAt, date(day: 26, hour: 13))
        try Persistence.toggle(task, in: context)
        XCTAssertNil(task.completedAt)
        XCTAssertNil(task.reminderAt)
        XCTAssertEqual(task.group(now: .now), .undated)
        try Persistence.remove(task, in: context)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PlannerTask>()), 0)
    }
}

