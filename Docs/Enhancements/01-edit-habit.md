# 1 — Edit an existing habit

**Status:** Done

## Problem

`AddHabitView` is the only writer in the app. Once a habit exists there is no
way to rename it, change its goal/budget, or move its reminder time. The only
recourse is deleting and re-creating, and `Habit.checkIns` has a
`.cascade` delete rule — so correcting a typo costs you the entire history.

## Approach

Turn `AddHabitView` into `HabitEditorView(habit: Habit?)`, where `nil` means
"create". One form, two modes:

| | Create (`habit == nil`) | Edit (`habit != nil`) |
|---|---|---|
| Title | New Habit | Edit Habit |
| Confirm button | Add | Save |
| On confirm | `modelContext.insert(...)` | mutate the existing model |
| Notifications | `reschedule(for:)` | `reschedule(for:)` (cancels + re-adds) |

State is seeded from the habit in `init` via `State(initialValue:)`. Editing
mutates the SwiftData model directly on save rather than on every keystroke, so
Cancel genuinely discards.

## Entry point

Tapping a row's content area opens the editor. The check-in button keeps its own
tap target (`.buttonStyle(.plain)` already isolates it), and delete stays on
swipe. A row therefore has two distinct actions: tap-to-edit and
button-to-check-in.

## Decisions

- **Kind stays editable.** Switching good → bad on a habit with history keeps
  the check-ins; they change meaning (completions → slips), which is the same
  reinterpretation the user is asking for by flipping the type. Switching to
  `bad` force-disables the reminder, matching create-mode rules.
- **`targetCount` is clamped** to the new period's `maxTargetCount` when the
  period changes, same as create mode.
- **Reminder time seeds from `reminderHour`/`reminderMinute`** on the model, not
  from "now".

## Files

- `Habits/Views/AddHabitView.swift` → renamed `Habits/Views/HabitEditorView.swift`
- `Habits/Views/HabitListView.swift` — row tap, edit sheet state
- `Habits.xcodeproj` — regenerated with `xcodegen` after the rename

## Outcome

Implemented. Builds clean (zero warnings) for the iOS Simulator and launches.

Automated UI verification of the tap-to-edit flow wasn't possible in this
environment — no `idb`, and `osascript` lacks assistive access — so the flow
itself is compile- and review-verified only. Manual check: add a habit, tap its
row, change the name/goal/reminder, Save.

## Later changes

- **Delete moved into the editor (#15).** Edit mode has a "Delete Habit" button
  with a confirmation dialog; swipe-to-delete on the list asks for the same
  confirmation.
- **The check-in button became a − n + stepper (#14).** Row taps outside the
  stepper still open the editor.
- **`maxTargetCount` and the period clamp are gone (#14).** Goal/budget is now a
  number field in the habit's unit, so the "clamped to the new period" decision
  above no longer applies.
