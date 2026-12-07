#if DEBUG
import Foundation
import SwiftData

/// Debug-only sample data. Launch with `-demoData` to get an in-memory store filled
/// with groups, habits and check-ins — the real store is never touched.
enum DemoData {
    static var isEnabled: Bool { ProcessInfo.processInfo.arguments.contains("-demoData") }

    @MainActor
    static func makeContainer() -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(
            for: Habit.self, HabitCheckIn.self, HabitGroup.self,
            configurations: config
        )
        seed(container.mainContext)
        return container
    }

    @MainActor
    private static func seed(_ context: ModelContext) {
        let health = HabitGroup(name: "Health")
        let learning = HabitGroup(name: "Learning")
        context.insert(health)
        context.insert(learning)

        func add(_ habit: Habit, to group: HabitGroup?, amounts: [Int], daysAgo: [Int]) {
            context.insert(habit)
            habit.group = group
            for (amount, days) in zip(amounts, daysAgo) {
                let date = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
                let checkIn = HabitCheckIn(date: date, amount: amount)
                context.insert(checkIn)
                checkIn.habit = habit
            }
        }

        add(Habit(name: "Drink water", kind: .good, targetCount: 8, unitName: "glasses"),
            to: health, amounts: [1, 1, 1, 1, 1, 1], daysAgo: [0, 0, 0, 0, 0, 0])
        add(Habit(name: "Smoking", kind: .bad, targetCount: 5, targetPeriod: .weekly, unitName: "cigarettes"),
            to: health, amounts: [2], daysAgo: [0])
        add(Habit(name: "Read", kind: .good, targetCount: 20, unitName: "pages", stepAmount: 10),
            to: learning, amounts: [10, 20, 20], daysAgo: [0, 1, 2])
        add(Habit(name: "Meditate", kind: .good, reminderEnabled: true),
            to: nil, amounts: [], daysAgo: [])
        add(Habit(name: "Doomscrolling", kind: .bad, targetCount: 60, unitName: "minutes", stepAmount: 15),
            to: nil, amounts: [30], daysAgo: [0])
    }
}
#endif
