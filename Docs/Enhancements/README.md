# HabitHappy — Enhancement Roadmap

The app ships as **HabitHappy** ("Habits and Hobbies for Happiness"). Only the
display name changed; the Xcode project, target, bundle id and folders are still
`Habits`.

Tracking file for planned work. Items are ordered by value-per-effort, not by
dependency. Update the **Status** column as work lands; link out to a detail
file (`NN-slug.md`) for anything large enough to need a design note.

Status values: `Planned` · `In Progress` · `Done` · `Deferred`

## Tier 1 — fills actual holes in what's there

| # | Enhancement | Status | Notes |
|---|---|---|---|
| 1 | [Edit an existing habit](01-edit-habit.md) | Done | No edit path exists today; delete cascades away all check-ins. |
| 2 | Undo / retroactive check-in | In Progress | Undo done: − on the row stepper removes the latest check-in in the current period (see [14](14-checkin-units-periods.md)). Still can't log a check-in for a past day. |
| 3 | Habit detail + history view | Planned | Check-in data is stored but never surfaced beyond streak + `n/m`. |
| 4 | Fix bad-habit semantics | Planned | Flame "streak" rewards slips; `isOverBudget` fires at exactly budget. |

## Tier 2 — meaningful new capability

| # | Enhancement | Status | Notes |
|---|---|---|---|
| 5 | Multi-count-per-day habits | Done | + allows repeat check-ins (safety cap 99/day). Superseded by #14: progress now sums check-in amounts. |
| 6 | iCloud sync | Planned | Model is already CloudKit-compliant (defaults + optional relationship). |
| 7 | Notification hardening | Planned | See breakdown below. |
| 8 | Home Screen widget + App Intents | Planned | Tap-to-check-in; also unlocks Siri/Shortcuts. |

| 14 | [Check-in stepper, units, periods](14-checkin-units-periods.md) | Done | − n + stepper; per-habit unit + step amount; long-press + for a custom amount; Day/Week/Month/Year; Fixed (Mon–Sun) or Rolling window. |
| 15 | Delete a habit from the editor | Done | "Delete Habit" in Edit Habit and swipe-to-delete both ask for confirmation first. |
| 18 | [Habit groups](18-habit-groups.md) | Done | Create/rename/delete groups; habits have no group by default (listed without a title or group bar) and move via the editor's Group picker; each group shows a −100%…+100% Break/Build bar. |

### 7 — Notification hardening breakdown

- Authorization is requested async at launch while a habit created in the first
  seconds calls `add` immediately — the request silently fails. Needs a
  reschedule-all pass after authorization resolves and on `.active`.
- The random reminder body is chosen once at scheduling time
  (`HabitNotificationScheduler.swift`) and then repeats verbatim forever, so the
  variety in `FeedbackMessages.reminderTemplates` is wasted.
- No `UNUserNotificationCenterDelegate`, so reminders don't appear in-app.
- Add a "Mark done" notification action for lock-screen check-in.

## Tier 3 — polish

| # | Enhancement | Status | Notes |
|---|---|---|---|
| 9 | Haptics on check-in | Planned | `.sensoryFeedback`; the toast alone feels thin. |
| 10 | Accessibility pass | Planned | Stepper buttons now have labels ("Check in" / "Add 10 pages", "Undo check-in"). Toast still isn't announced; rest of the app unaudited. |
| 11 | Archive instead of delete + manual reorder | Planned | List is hard-sorted by `createdAt`. |
| 12 | Dark mode colors | Planned | `HabitTheme` hardcodes RGB literals with no dark variants. |
| 13 | Test target | Planned | None in `project.yml`; `currentStreak`/`periodProgress`/`periodInterval` are pure and timezone-fragile. |

## Branding

| # | Item | Status | Notes |
|---|---|---|---|
| 16 | Rename to HabitHappy | Done | `CFBundleDisplayName` in `project.yml` + `Info.plist`; main screen title. Project/code names unchanged by choice. |
| 17 | App icon | In Progress | HH Monogram chosen (teal H with + crossbar, red H with −, orange smile) — option 3 of the [logo options page](https://claude.ai/artifact/6FT2Q9ZCgyf5Nz3y3mf7wZ). Added as `AppIcon-1024.png`. On the iOS 26.5 simulator it appeared inside a dark frame; unconfirmed whether a layered (Icon Composer) icon is needed. |
