import SwiftUI
import SwiftData

@main
struct HabitsApp: App {
    var body: some Scene {
        WindowGroup {
            HabitListView()
                .task {
                    #if DEBUG
                    // Demo screenshots shouldn't be covered by the permission prompt.
                    if DemoData.isEnabled { return }
                    #endif
                    HabitNotificationScheduler.requestAuthorizationIfNeeded()
                }
        }
        .modelContainer(Self.container)
    }

    @MainActor
    private static let container: ModelContainer = {
        #if DEBUG
        if DemoData.isEnabled { return DemoData.makeContainer() }
        #endif
        return try! ModelContainer(for: Habit.self, HabitCheckIn.self, HabitGroup.self)
    }()
}
