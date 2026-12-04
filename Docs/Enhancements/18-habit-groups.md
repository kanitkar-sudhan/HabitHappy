# 18 — Habit groups

**Status:** Done (branch `feature-habit-groups`)

## Intent

1. Users can create groups (e.g. Health, Learning).
2. A habit is created inside a group, or has no group (the default).
3. A habit can be moved between groups.
4. Each group shows its progress as percentages.

## List layout

Groups replace the old Good / Bad sections. Each group is a section, in creation
order. Good and bad habits sit together in a group and are told apart by their
row tint.

**Habits without a group are not a group.** They're listed last, each in its own
card (a separate untitled section with compact spacing) so they don't read as a
group, and with no group-level tracking.

Section header:

```
Health                                   ⋯
████████████│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
Break −40%                    Build +72%
```

- **⋯ menu**: Add Habit (pre-selects this group), Rename,
  Delete Group.
- An empty group shows an "Add a habit to this group" row.
- The toolbar **+** is now a menu: New Habit / New Group.
- New and Rename use an alert with a text field; blank names are ignored.

## Group score: diverging bar

A bar from −100% to +100% with 0 in the middle (`GroupProgressBar`):

| Side | Value | Per habit | Group value |
|---|---|---|---|
| Right, teal | **Build** | goal progress this period, `completed / target`, capped at 100% | average over the group's good habits |
| Left, red | **Break** | budget used this period, `completed / target` (can exceed 100%) | average over the group's bad habits, capped at 100% |

- A side with no habits of that kind is left empty and its label hidden.
- ⚠ appears next to Break when **any** bad habit in the group is over its
  budget (strictly more than the budget).
- Labels follow the chosen label style (Build/Break, Do More/Do Less, …), and
  0% is shown without a sign.
- Each habit is scored over its own period and window (#14), so habits with
  different units and periods average fairly.

Alternatives considered: two stacked bars, twin rings, a single net score. The
diverging bar was chosen as the most compact way to show both sides at once.

## Moving habits

The habit editor has a **Group** picker (None + all groups). Changing it
and saving moves the habit; its check-in history comes with it.

## Deleting a group

Asks for confirmation. Its habits and their history are kept and become
ungrouped (`deleteRule: .nullify`, and the code also clears `habit.group`
explicitly before deleting).

## Data model

```swift
@Model final class HabitGroup {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date()
    @Relationship(deleteRule: .nullify, inverse: \Habit.group)
    var habits: [Habit] = []
}

@Model final class Habit {
    // …
    var group: HabitGroup?           // nil = not in a group
    var goalProgress: Double         // good habits, 0...1
    var budgetUsed: Double           // bad habits, may exceed 1
}

struct GroupScore { build: Double?; breakUsed: Double?; isOverBudget: Bool }
```

The new property is optional and the new model has defaults, so existing data
migrates automatically: every existing habit starts out with no group.

## Not done

- No manual reordering of groups or habits (groups sort by creation date;
  see #11).
- No "Move to…" shortcut on the row itself; moving is done in the editor.
- Group progress is for the current period only; history is #3.

## Files

- `Habits/Models/HabitGroup.swift` (new) — `HabitGroup`, `GroupScore`
- `Habits/Views/GroupProgressBar.swift` (new) — the diverging bar
- `Habits/Models/Habit.swift` — `group`, `goalProgress`, `budgetUsed`
- `Habits/Views/HabitListView.swift` — group sections, headers, group create/rename/delete
- `Habits/Views/HabitEditorView.swift` — Group picker, pre-selected group
- `Habits/Views/LabelStyleSettingsView.swift` — wording now refers to labels, not sections
- `Habits/HabitsApp.swift` — `HabitGroup` added to the model container
- `Habits.xcodeproj` — regenerated with `xcodegen`

## Outcome

Builds clean for the iOS Simulator. The bar was rendered off-device for four
cases (both kinds, good only, over budget, empty period) and looks as designed.
The list, menus and editor flows are compile- and review-verified only; the
simulator can't be driven from this environment.
