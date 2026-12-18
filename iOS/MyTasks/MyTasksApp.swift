import SwiftUI
import SwiftData

@main
@MainActor
struct MyTasksApp: App {
    @State private var container: ModelContainer?
    @State private var storeFailed = false

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
                    TodayView()
                        .modelContainer(container)
                } else if storeFailed {
                    ContentUnavailableView {
                        Label("Не удалось открыть список", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("Проверьте свободное место. Приложение не удаляет прежние записи.")
                    } actions: {
                        Button("Повторить", action: loadStore)
                    }
                } else {
                    ProgressView("Открываем задачи…").onAppear(perform: loadStore)
                }
            }
            .environment(\.locale, Locale(identifier: "ru_RU"))
            .tint(Brand.accent)
        }
    }

    private func loadStore() {
        do {
            let store = try Persistence.makeContainer()
            try Persistence.seedIfNeeded(in: store.mainContext)
            container = store
            storeFailed = false
        } catch {
            storeFailed = true
        }
    }
}

