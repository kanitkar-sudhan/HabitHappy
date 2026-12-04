import SwiftUI
import SwiftData

@main
struct HabitsApp: App {
    var body: some Scene {
        WindowGroup {
            HabitListView()
                .task {
                    HabitNotificationScheduler.requestAuthorizationIfNeeded()
                }
        }
        .modelContainer(for: [Habit.self, HabitCheckIn.self, HabitGroup.self])
    }
}
