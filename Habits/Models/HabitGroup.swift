import Foundation
import SwiftData

/// A user-made collection of habits, e.g. "Health" or "Learning". Habits without a
/// group are listed on their own, with no title or group tracking.
@Model
final class HabitGroup {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date()

    /// Deleting a group keeps its habits; they become ungrouped.
    @Relationship(deleteRule: .nullify, inverse: \Habit.group)
    var habits: [Habit] = []

    init(name: String) {
        self.name = name
        self.createdAt = Date()
    }
}

/// A group's score for the current periods, split by habit kind so good and bad
/// habits can be drawn on opposite sides of a diverging bar.
struct GroupScore {
    /// Average goal progress of the good habits, 0...1. Nil if there are none.
    var build: Double?
    /// Average budget used by the bad habits, 0...1 (capped). Nil if there are none.
    var breakUsed: Double?
    /// True if any bad habit has gone past its budget this period.
    var isOverBudget: Bool

    init(build: Double?, breakUsed: Double?, isOverBudget: Bool) {
        self.build = build
        self.breakUsed = breakUsed
        self.isOverBudget = isOverBudget
    }

    init(habits: [Habit]) {
        let good = habits.filter { $0.kind == .good }
        let bad = habits.filter { $0.kind == .bad }
        build = good.isEmpty ? nil : good.map(\.goalProgress).reduce(0, +) / Double(good.count)
        breakUsed = bad.isEmpty ? nil : min(bad.map(\.budgetUsed).reduce(0, +) / Double(bad.count), 1)
        isOverBudget = bad.contains { $0.budgetUsed > 1 }
    }
}
