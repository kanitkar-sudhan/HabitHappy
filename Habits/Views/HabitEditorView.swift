import SwiftUI
import SwiftData

/// Creates a new habit when `habit` is nil, edits it in place otherwise.
struct HabitEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage(HabitLabelStyle.storageKey) private var labelStyleRaw = HabitLabelStyle.buildBreak.rawValue

    @Query(sort: \HabitGroup.createdAt) private var groups: [HabitGroup]

    private let habit: Habit?

    @State private var name: String
    @State private var group: HabitGroup?
    @State private var kind: HabitKind
    @State private var targetPeriod: HabitPeriod
    @State private var window: HabitWindow
    @State private var targetText: String
    @State private var unitName: String
    @State private var stepText: String
    @State private var reminderEnabled: Bool
    @State private var reminderTime: Date
    @State private var isConfirmingDelete = false

    /// `group` pre-selects a group for a new habit; for an existing habit its own group wins.
    init(habit: Habit? = nil, group: HabitGroup? = nil) {
        self.habit = habit
        _name = State(initialValue: habit?.name ?? "")
        _group = State(initialValue: habit == nil ? group : habit?.group)
        _kind = State(initialValue: habit?.kind ?? .good)
        _targetPeriod = State(initialValue: habit?.targetPeriod ?? .daily)
        _window = State(initialValue: habit?.window ?? .fixed)
        _targetText = State(initialValue: String(habit?.targetCount ?? 1))
        _unitName = State(initialValue: habit?.unitName ?? "times")
        _stepText = State(initialValue: String(habit?.stepAmount ?? 1))
        _reminderEnabled = State(initialValue: habit?.reminderEnabled ?? false)
        _reminderTime = State(
            initialValue: Calendar.current.date(
                bySettingHour: habit?.reminderHour ?? 9,
                minute: habit?.reminderMinute ?? 0,
                second: 0,
                of: .now
            ) ?? .now
        )
    }

    private var isEditing: Bool { habit != nil }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var targetCount: Int? { Int(targetText).flatMap { $0 > 0 ? $0 : nil } }
    private var stepAmount: Int? { Int(stepText).flatMap { $0 > 0 ? $0 : nil } }

    private var trimmedUnit: String {
        let unit = unitName.trimmingCharacters(in: .whitespacesAndNewlines)
        return unit.isEmpty ? "times" : unit
    }

    private var isValid: Bool { !trimmedName.isEmpty && targetCount != nil && stepAmount != nil }

    private var labelStyle: HabitLabelStyle { HabitLabelStyle(rawValue: labelStyleRaw) ?? .buildBreak }

    var body: some View {
        NavigationStack {
            Form {
                Section("Habit") {
                    TextField("e.g. Drink water, Smoking", text: $name)
                    Picker("Group", selection: $group) {
                        Text("Standalone").tag(HabitGroup?.none)
                        ForEach(groups) { group in
                            Text(group.name).tag(HabitGroup?.some(group))
                        }
                    }
                }

                Section {
                    Picker("Type", selection: $kind) {
                        ForEach(HabitKind.allCases) { kind in
                            Text(labelStyle.shortTitle(for: kind)).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(kind == .good
                         ? "Check in daily and build a streak. You'll get kudos each time."
                         : "Check in on days you slip up. You'll get encouragement, not shame.")
                }

                Section {
                    LabeledContent("Unit") {
                        TextField("times", text: $unitName)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Habit.suggestedUnits, id: \.self) { unit in
                                Button(unit) { unitName = unit }
                                    .buttonStyle(.bordered)
                                    .buttonBorderShape(.capsule)
                                    .controlSize(.small)
                                    .tint(unit == trimmedUnit ? kind.accentColor : .secondary)
                            }
                        }
                    }
                } footer: {
                    Text("What you count, e.g. pages read or cigarettes smoked. Pick one or type your own.")
                }

                Section {
                    LabeledContent(kind.targetLabel) {
                        HStack(spacing: 6) {
                            TextField("1", text: $targetText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                            Text(trimmedUnit)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Picker("Per", selection: $targetPeriod) {
                        ForEach(HabitPeriod.allCases) { period in
                            Text(period.label).tag(period)
                        }
                    }
                    if targetPeriod != .daily {
                        Picker("Progress window", selection: $window) {
                            ForEach(HabitWindow.allCases) { window in
                                Text(window.label).tag(window)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    LabeledContent("Each + adds") {
                        HStack(spacing: 6) {
                            TextField("1", text: $stepText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                            Text(trimmedUnit)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text(kind.targetLabel)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        let target = "\(targetCount ?? 0) \(trimmedUnit) per \(targetPeriod.label.lowercased())"
                        Text(kind == .good
                             ? "Aim for at least \(target)."
                             : "Try to stay at or under \(target).")
                        if targetPeriod != .daily {
                            Text(window.description(for: targetPeriod))
                        }
                        Text("Long-press + on the list to log a different amount.")
                    }
                }

                if kind == .good {
                    Section {
                        Toggle("Remind me", isOn: $reminderEnabled)
                        if reminderEnabled {
                            DatePicker(
                                "Reminder time",
                                selection: $reminderTime,
                                displayedComponents: .hourAndMinute
                            )
                        }
                    } header: {
                        Text("Reminder")
                    } footer: {
                        Text("A daily notification to encourage you to \(name.isEmpty ? "do this habit" : name.lowercased()).")
                    }
                }

                if isEditing {
                    Section {
                        Button("Delete Habit", role: .destructive) {
                            isConfirmingDelete = true
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .confirmationDialog(
                "Delete \"\(habit?.name ?? "")\"?",
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Delete Habit", role: .destructive) { delete() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This also deletes all of its check-in history. This can't be undone.")
            }
            .navigationTitle(isEditing ? "Edit Habit" : "New Habit")
            .tint(kind.accentColor)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .disabled(!isValid)
                }
            }
        }
    }

    private func save() {
        guard let target = targetCount, let step = stepAmount else { return }
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: reminderTime)
        let minute = calendar.component(.minute, from: reminderTime)
        // Reminders only make sense for habits you're trying to do, not avoid.
        let wantsReminder = kind == .good && reminderEnabled

        let saved: Habit
        if let habit {
            habit.name = trimmedName
            habit.kind = kind
            habit.targetCount = target
            habit.targetPeriod = targetPeriod
            habit.window = window
            habit.unitName = trimmedUnit
            habit.stepAmount = step
            habit.group = group
            habit.reminderEnabled = wantsReminder
            habit.reminderHour = hour
            habit.reminderMinute = minute
            saved = habit
        } else {
            let habit = Habit(
                name: trimmedName,
                kind: kind,
                targetCount: target,
                targetPeriod: targetPeriod,
                window: window,
                unitName: trimmedUnit,
                stepAmount: step,
                reminderEnabled: wantsReminder,
                reminderHour: hour,
                reminderMinute: minute
            )
            modelContext.insert(habit)
            habit.group = group
            saved = habit
        }

        HabitNotificationScheduler.reschedule(for: saved)
        dismiss()
    }

    private func delete() {
        guard let habit else { return }
        HabitNotificationScheduler.cancel(for: habit)
        modelContext.delete(habit)
        dismiss()
    }
}

#Preview("New") {
    HabitEditorView()
        .modelContainer(for: [Habit.self, HabitCheckIn.self, HabitGroup.self], inMemory: true)
}

#Preview("Edit") {
    HabitEditorView(habit: Habit(name: "Read", kind: .good, targetCount: 20, unitName: "pages", stepAmount: 10))
        .modelContainer(for: [Habit.self, HabitCheckIn.self, HabitGroup.self], inMemory: true)
}
