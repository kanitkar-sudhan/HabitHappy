import Foundation
import SwiftData

enum HabitKind: String, Codable, CaseIterable, Identifiable {
    case good
    case bad

    var id: String { rawValue }

    var label: String {
        switch self {
        case .good: "Good Habit"
        case .bad: "Bad Habit"
        }
    }

    /// "Goal" for good habits (aim for at least X), "Budget" for bad habits (aim for at most X).
    var targetLabel: String {
        switch self {
        case .good: "Goal"
        case .bad: "Budget"
        }
    }
}

enum HabitPeriod: String, Codable, CaseIterable, Identifiable {
    case daily
    case weekly
    case monthly
    case yearly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .daily: "Day"
        case .weekly: "Week"
        case .monthly: "Month"
        case .yearly: "Year"
        }
    }

    var calendarComponent: Calendar.Component {
        switch self {
        case .daily: .day
        case .weekly: .weekOfYear
        case .monthly: .month
        case .yearly: .year
        }
    }

    /// Length of the rolling window, in days.
    var rollingDays: Int {
        switch self {
        case .daily: 1
        case .weekly: 7
        case .monthly: 30
        case .yearly: 365
        }
    }

    /// Label for the period progress, e.g. "this week" or "last 7 days".
    func shortLabel(for window: HabitWindow) -> String {
        switch (self, window) {
        case (.daily, _): "today"
        case (.weekly, .fixed): "this week"
        case (.monthly, .fixed): "this month"
        case (.yearly, .fixed): "this year"
        case (_, .rolling): "last \(rollingDays) days"
        }
    }
}

/// Whether progress is measured over the calendar period (Mon–Sun, 1st–end of month)
/// or a rolling window ending today (last 7 / 30 days). Irrelevant for daily habits.
enum HabitWindow: String, Codable, CaseIterable, Identifiable {
    case fixed
    case rolling

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fixed: "Fixed"
        case .rolling: "Rolling"
        }
    }

    func description(for period: HabitPeriod) -> String {
        switch (self, period) {
        case (.fixed, .weekly): "Counts Monday to Sunday, then resets."
        case (.fixed, .yearly): "Counts January 1 to December 31, then resets."
        case (.fixed, _): "Counts from the 1st to the end of the month, then resets."
        case (.rolling, _): "Always counts the last \(period.rollingDays) days, including today."
        }
    }
}

@Model
final class Habit {
    var id: UUID = UUID()
    var name: String = ""
    var kindRaw: String = HabitKind.good.rawValue
    var createdAt: Date = Date()

    /// Goal or budget, measured in `unitName` per period (e.g. 20 pages per day).
    var targetCount: Int = 1
    var targetPeriodRaw: String = HabitPeriod.daily.rawValue
    var windowRaw: String = HabitWindow.fixed.rawValue

    /// Free-text unit, e.g. "pages" or "cigarettes". "times" means a plain counter.
    var unitName: String = "times"
    /// How much one tap on + adds.
    var stepAmount: Int = 1

    var reminderEnabled: Bool = false
    var reminderHour: Int = 9
    var reminderMinute: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \HabitCheckIn.habit)
    var checkIns: [HabitCheckIn] = []

    /// Nil means the habit isn't in a group.
    var group: HabitGroup?

    var kind: HabitKind {
        get { HabitKind(rawValue: kindRaw) ?? .good }
        set { kindRaw = newValue.rawValue }
    }

    var targetPeriod: HabitPeriod {
        get { HabitPeriod(rawValue: targetPeriodRaw) ?? .daily }
        set { targetPeriodRaw = newValue.rawValue }
    }

    var window: HabitWindow {
        get { HabitWindow(rawValue: windowRaw) ?? .fixed }
        set { windowRaw = newValue.rawValue }
    }

    /// e.g. "this week", "last 7 days".
    var periodLabel: String { targetPeriod.shortLabel(for: window) }

    /// Quick picks offered in the editor; any other text is allowed too.
    static let suggestedUnits = ["times", "pages", "minutes", "glasses", "steps", "km", "cigarettes", "drinks"]

    /// Safety cap on check-ins per day, so the + button can't run away.
    static let maxCheckInsPerDay = 99

    /// Stable identifier used for scheduling/cancelling local notifications.
    var notificationIdentifier: String { "habit-reminder-\(id.uuidString)" }

    init(
        name: String,
        kind: HabitKind,
        targetCount: Int = 1,
        targetPeriod: HabitPeriod = .daily,
        window: HabitWindow = .fixed,
        unitName: String = "times",
        stepAmount: Int = 1,
        reminderEnabled: Bool = false,
        reminderHour: Int = 9,
        reminderMinute: Int = 0
    ) {
        self.name = name
        self.kindRaw = kind.rawValue
        self.createdAt = Date()
        self.targetCount = targetCount
        self.targetPeriodRaw = targetPeriod.rawValue
        self.windowRaw = window.rawValue
        self.unitName = unitName
        self.stepAmount = stepAmount
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
    }

    /// True if there's a check-in for today's calendar date.
    func isCheckedIn(on date: Date = .now, calendar: Calendar = .current) -> Bool {
        checkIns.contains { calendar.isDate($0.date, inSameDayAs: date) }
    }

    /// Number of check-ins recorded on the given calendar date.
    func checkInCount(on date: Date = .now, calendar: Calendar = .current) -> Int {
        checkIns.filter { calendar.isDate($0.date, inSameDayAs: date) }.count
    }

    /// The current goal/budget period: a calendar day/week (Mon–Sun)/month, or a rolling
    /// window of days ending today.
    func periodInterval(asOf date: Date = .now, calendar: Calendar = .current) -> DateInterval? {
        var calendar = calendar
        calendar.firstWeekday = 2 // Monday
        if window == .rolling && targetPeriod != .daily {
            let today = calendar.startOfDay(for: date)
            guard
                let start = calendar.date(byAdding: .day, value: -(targetPeriod.rollingDays - 1), to: today),
                let end = calendar.date(byAdding: .day, value: 1, to: today)
            else { return nil }
            return DateInterval(start: start, end: end)
        }
        return calendar.dateInterval(of: targetPeriod.calendarComponent, for: date)
    }

    /// The most recent check-in in the current period, if any — the one an undo removes.
    func latestCheckInInPeriod(asOf date: Date = .now, calendar: Calendar = .current) -> HabitCheckIn? {
        guard let interval = periodInterval(asOf: date, calendar: calendar) else { return nil }
        return checkIns
            .filter { interval.contains($0.date) }
            .max { $0.date < $1.date }
    }

    /// Consecutive days (ending today or yesterday) with a check-in.
    var currentStreak: Int {
        let calendar = Calendar.current
        let days = Set(checkIns.map { calendar.startOfDay(for: $0.date) })
        guard !days.isEmpty else { return 0 }

        var streak = 0
        var cursor = calendar.startOfDay(for: .now)

        // Allow the streak to still "count" if today hasn't been checked in yet,
        // as long as yesterday was — the streak isn't broken until a day is missed.
        if !days.contains(cursor) {
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }

        while days.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// Total amount (in `unitName`) recorded during the current goal/budget period, vs. the target.
    func periodProgress(asOf date: Date = .now, calendar: Calendar = .current) -> (completed: Int, target: Int) {
        guard let interval = periodInterval(asOf: date, calendar: calendar) else {
            return (0, targetCount)
        }
        let completed = checkIns
            .filter { interval.contains($0.date) }
            .reduce(0) { $0 + $1.amount }
        return (completed, targetCount)
    }

    /// Good habits: progress toward the goal this period, capped at 1.
    var goalProgress: Double {
        let progress = periodProgress()
        return min(Double(progress.completed) / Double(max(progress.target, 1)), 1)
    }

    /// Bad habits: share of the budget used this period. Can exceed 1 when over budget.
    var budgetUsed: Double {
        let progress = periodProgress()
        return Double(progress.completed) / Double(max(progress.target, 1))
    }

    /// For bad habits, whether the current period's usage has reached or exceeded the budget.
    var isOverBudget: Bool {
        guard kind == .bad else { return false }
        let progress = periodProgress()
        return progress.completed >= progress.target
    }
}

@Model
final class HabitCheckIn {
    var date: Date = Date()
    /// How much was done (or slipped) in this check-in, in the habit's unit.
    var amount: Int = 1
    var habit: Habit?

    init(date: Date = .now, amount: Int = 1) {
        self.date = date
        self.amount = amount
    }
}
