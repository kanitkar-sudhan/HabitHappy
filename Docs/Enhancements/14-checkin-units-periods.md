# 14 — Check-in stepper, units and periods

**Status:** Done

Covers the check-in redesign plus the multi-count (#5), undo (part of #2),
units, yearly period and fixed/rolling window work, which all landed together.

## Problem

- The check-in control was an unlabeled circle: not obvious, and a mis-tap
  couldn't be undone.
- Only one check-in per day was allowed, and progress counted *days*, so
  "drink water 8x/day" or "read 20 pages/day" couldn't be expressed.
- Bad habits like smoking need a count of *events* across a period (0 on most
  days, 3 on a slip day) against a weekly budget.
- Periods stopped at a month, and weeks/months were always calendar-aligned.

## Row UI

```
Read                                  ( − )  10  ( + )
🔥 4 day streak · 10/20 pages today
```

- **+** adds the habit's step amount. Teal for good habits, red for bad; grey
  and disabled at the safety cap of 99 check-ins per day.
- **Long-press +** opens a menu ("Log a different amount…") and an alert to
  type a custom amount. Implemented as `Menu(primaryAction:)`.
- **The number** is the total for the current period, not today.
- **−** deletes the most recent check-in in the current period (its whole
  amount). Disabled when the period total is 0.
- The caption reads `completed/target unit periodLabel`, e.g. "3/5 cigarettes
  this week" or "12/20 pages last 7 days".

## Editor

Goal/Budget section, top to bottom:

| Field | Notes |
|---|---|
| Unit | Free text; quick-pick chips: times, pages, minutes, glasses, steps, km, cigarettes, drinks. Blank saves as "times". |
| Goal / Budget | Number field (whole numbers ≥ 1), shown with the unit. Replaces the old stepper and `maxTargetCount`. |
| Per | Day / Week / Month / Year |
| Progress window | Fixed / Rolling, shown only when the period is longer than a day |
| Each + adds | Whole number ≥ 1 |

Save is disabled until the name, goal and step amount are valid.

## Periods and windows

| Period | Fixed | Rolling |
|---|---|---|
| Day | today | today |
| Week | Monday–Sunday (forced via `firstWeekday = 2`, regardless of region) — "this week" | last 7 days incl. today — "last 7 days" |
| Month | 1st–end of month — "this month" | last 30 days — "last 30 days" |
| Year | Jan 1–Dec 31 — "this year" | last 365 days — "last 365 days" |

`Habit.periodInterval(asOf:)` returns the current window; `periodProgress`,
`latestCheckInInPeriod` and `isOverBudget` all go through it.

## Data model

```swift
enum HabitPeriod { case daily, weekly, monthly, yearly }   // + rollingDays, shortLabel(for:)
enum HabitWindow { case fixed, rolling }                   // stored as windowRaw

@Model final class Habit {
    var targetCount: Int = 1          // goal/budget in `unitName` per period
    var targetPeriodRaw: String       // HabitPeriod
    var windowRaw: String = "fixed"   // HabitWindow
    var unitName: String = "times"
    var stepAmount: Int = 1           // what one tap on + adds
    var checkIns: [HabitCheckIn]
}

@Model final class HabitCheckIn {
    var date: Date = Date()
    var amount: Int = 1               // in the habit's unit
    var habit: Habit?
}
```

Every new property has a default, so existing stores migrate without a
migration plan: old habits read as "times", 1 per tap, fixed window, and old
check-ins count as 1 each. Amounts are whole numbers to avoid changing
`targetCount`'s type; decimals (e.g. 2.5 km) would need new `Double` fields.

## Unchanged

- **Streaks** still count consecutive days with at least one check-in,
  regardless of amount or period. Fixing what a streak means for bad habits is
  #4.
- **`isOverBudget`** still fires at exactly the budget (`>=`), also #4.
- The feedback toast shows on every + (including custom amounts), not on −.

## Files

- `Habits/Models/Habit.swift` — `HabitPeriod.yearly`, `HabitWindow`, unit/step/amount fields, `periodInterval`, `latestCheckInInPeriod`, summed `periodProgress`
- `Habits/Views/HabitListView.swift` — stepper, long-press custom amount, undo
- `Habits/Views/HabitEditorView.swift` — unit, goal, period, window and step fields

## Outcome

Builds clean for the iOS Simulator. The interactions (stepper, long-press,
editor fields) are compile- and review-verified only: the simulator can't be
driven from this environment. The Monday-start and rolling-week date math was
checked with a standalone Swift script.
