import SwiftUI
import SwiftData

/// Request to open the editor for a new habit, optionally pre-placed in a group.
private struct NewHabitRequest: Identifiable {
    let id = UUID()
    let group: HabitGroup?
}

/// Request to name a group: `group == nil` creates one, otherwise renames it.
private struct GroupNameRequest: Identifiable {
    let id = UUID()
    let group: HabitGroup?
}

struct HabitListView: View {
    @Query(sort: \Habit.createdAt) private var habits: [Habit]
    @Query(sort: \HabitGroup.createdAt) private var groups: [HabitGroup]
    @Environment(\.modelContext) private var modelContext
    @AppStorage(HabitLabelStyle.storageKey) private var labelStyleRaw = HabitLabelStyle.buildBreak.rawValue

    @State private var newHabitRequest: NewHabitRequest?
    @State private var isPresentingLabelSettings = false
    @State private var editingHabit: Habit?
    @State private var feedback: FeedbackToast?
    @State private var habitPendingDeletion: Habit?
    @State private var customAmountHabit: Habit?
    @State private var customAmountText = ""
    @State private var groupNameRequest: GroupNameRequest?
    @State private var groupNameText = ""
    @State private var groupPendingDeletion: HabitGroup?

    private var labelStyle: HabitLabelStyle { HabitLabelStyle(rawValue: labelStyleRaw) ?? .buildBreak }
    private var ungroupedHabits: [Habit] { habits.filter { $0.group == nil } }

    private func habits(in group: HabitGroup) -> [Habit] {
        habits.filter { $0.group?.id == group.id }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(groups) { group in
                    let members = habits(in: group)
                    // The title and bar are the card's first row, so the group reads as one unit.
                    Section {
                        groupHeader(group, members: members)
                            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 6, trailing: 16))
                            .listRowBackground(Color(.systemGray5))
                        if members.isEmpty {
                            Button("Add a habit to this group") {
                                newHabitRequest = NewHabitRequest(group: group)
                            }
                            .foregroundStyle(.secondary)
                        }
                        habitRows(members)
                    }
                    .listSectionSpacing(36)
                }

                // Habits without a group aren't a group: each gets its own card (no title,
                // no group-level tracking), separated by a slight gap.
                ForEach(ungroupedHabits) { habit in
                    Section {
                        habitRows([habit])
                    }
                    .listSectionSpacing(6)
                }

                if habits.isEmpty && groups.isEmpty {
                    ContentUnavailableView(
                        "No Habits Yet",
                        systemImage: "checkmark.circle",
                        description: Text("Tap + to add your first habit, or a group to organise them.")
                    )
                }
            }
            .navigationTitle("HabitHappy")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        isPresentingLabelSettings = true
                    } label: {
                        Image(systemName: "textformat")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("New Habit", systemImage: "checkmark.circle") {
                            newHabitRequest = NewHabitRequest(group: nil)
                        }
                        Button("New Group", systemImage: "folder.badge.plus") {
                            groupNameText = ""
                            groupNameRequest = GroupNameRequest(group: nil)
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add")
                }
            }
            .confirmationDialog(
                "Delete \"\(habitPendingDeletion?.name ?? "")\"?",
                isPresented: Binding(
                    get: { habitPendingDeletion != nil },
                    set: { if !$0 { habitPendingDeletion = nil } }
                ),
                titleVisibility: .visible,
                presenting: habitPendingDeletion
            ) { habit in
                Button("Delete Habit", role: .destructive) { delete(habit) }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("This also deletes all of its check-in history. This can't be undone.")
            }
            .confirmationDialog(
                "Delete group \"\(groupPendingDeletion?.name ?? "")\"?",
                isPresented: Binding(
                    get: { groupPendingDeletion != nil },
                    set: { if !$0 { groupPendingDeletion = nil } }
                ),
                titleVisibility: .visible,
                presenting: groupPendingDeletion
            ) { group in
                Button("Delete Group", role: .destructive) { delete(group) }
                Button("Cancel", role: .cancel) {}
            } message: { group in
                Text(group.habits.isEmpty
                     ? "The group is empty."
                     : "Its \(group.habits.count) habit(s) and their history are kept and become ungrouped.")
            }
            .alert(
                groupNameRequest?.group == nil ? "New Group" : "Rename Group",
                isPresented: Binding(
                    get: { groupNameRequest != nil },
                    set: { if !$0 { groupNameRequest = nil } }
                ),
                presenting: groupNameRequest
            ) { request in
                TextField("e.g. Health, Learning", text: $groupNameText)
                Button(request.group == nil ? "Create" : "Save") { saveGroupName(request) }
                Button("Cancel", role: .cancel) {}
            }
            .alert(
                "Log \(customAmountHabit?.unitName ?? "amount")",
                isPresented: Binding(
                    get: { customAmountHabit != nil },
                    set: { if !$0 { customAmountHabit = nil } }
                ),
                presenting: customAmountHabit
            ) { habit in
                TextField("Amount", text: $customAmountText)
                    .keyboardType(.numberPad)
                Button("Add") {
                    if let amount = Int(customAmountText), amount > 0 {
                        checkIn(habit, amount: amount)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { habit in
                Text("How many \(habit.unitName) for \(habit.name)?")
            }
            .sheet(item: $newHabitRequest) { request in
                HabitEditorView(group: request.group)
            }
            .sheet(item: $editingHabit) { habit in
                HabitEditorView(habit: habit)
            }
            .sheet(isPresented: $isPresentingLabelSettings) {
                LabelStyleSettingsView()
            }
            .overlay(alignment: .bottom) {
                if let feedback {
                    FeedbackToastView(toast: feedback)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private func habitRows(_ list: [Habit]) -> some View {
        ForEach(list) { habit in
            HabitRow(
                habit: habit,
                onCheckIn: { checkIn(habit) },
                onCustomAmount: {
                    customAmountText = ""
                    customAmountHabit = habit
                },
                onUndo: { undoCheckIn(habit) },
                onEdit: { editingHabit = habit }
            )
        }
        .onDelete { confirmDelete(list, at: $0) }
    }

    /// Section header: group name, its actions and the diverging score bar.
    private func groupHeader(_ group: HabitGroup, members: [Habit]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(group.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Menu {
                    Button("Add Habit", systemImage: "plus") {
                        newHabitRequest = NewHabitRequest(group: group)
                    }
                    Button("Rename", systemImage: "pencil") {
                        groupNameText = group.name
                        groupNameRequest = GroupNameRequest(group: group)
                    }
                    Button("Delete Group", systemImage: "trash", role: .destructive) {
                        groupPendingDeletion = group
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                }
                .accessibilityLabel("\(group.name) options")
            }
            if !members.isEmpty {
                GroupProgressBar(score: GroupScore(habits: members), labelStyle: labelStyle)
            }
        }
    }

    private func checkIn(_ habit: Habit, amount: Int? = nil) {
        guard habit.checkInCount() < Habit.maxCheckInsPerDay else { return }
        let checkIn = HabitCheckIn(amount: amount ?? habit.stepAmount)
        checkIn.habit = habit
        habit.checkIns.append(checkIn)
        modelContext.insert(checkIn)

        let toast = FeedbackToast(kind: habit.kind, message: FeedbackMessages.message(for: habit.kind))
        withAnimation(.spring) {
            feedback = toast
        }
        Task {
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation(.spring) {
                if feedback?.id == toast.id {
                    feedback = nil
                }
            }
        }
    }

    private func undoCheckIn(_ habit: Habit) {
        guard let latest = habit.latestCheckInInPeriod() else { return }
        habit.checkIns.removeAll { $0 === latest }
        modelContext.delete(latest)
    }

    /// Swipe-to-delete only asks; the habit is removed once the user confirms.
    private func confirmDelete(_ list: [Habit], at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        habitPendingDeletion = list[index]
    }

    private func delete(_ habit: Habit) {
        HabitNotificationScheduler.cancel(for: habit)
        modelContext.delete(habit)
    }

    private func saveGroupName(_ request: GroupNameRequest) {
        let name = groupNameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        if let group = request.group {
            group.name = name
        } else {
            modelContext.insert(HabitGroup(name: name))
        }
    }

    /// The group goes; its habits (and their history) become ungrouped.
    private func delete(_ group: HabitGroup) {
        for habit in group.habits {
            habit.group = nil
        }
        modelContext.delete(group)
    }
}

private struct HabitRow: View {
    let habit: Habit
    let onCheckIn: () -> Void
    let onCustomAmount: () -> Void
    let onUndo: () -> Void
    let onEdit: () -> Void

    private var canCheckIn: Bool { habit.checkInCount() < Habit.maxCheckInsPerDay }
    private var progress: (completed: Int, target: Int) { habit.periodProgress() }

    var body: some View {
        HStack {
            // Tapping anywhere but the check-in stepper opens the editor.
            Button(action: onEdit) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(habit.name)
                                .font(.body)
                            if habit.reminderEnabled {
                                Image(systemName: "bell.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        HStack(spacing: 10) {
                            if habit.currentStreak > 0 {
                                // Plain HStack, not Label: inside list rows Label puts the icon in a
                                // fixed-width column, leaving a gap before the text.
                                HStack(spacing: 3) {
                                    Image(systemName: "flame.fill")
                                    Text("\(habit.currentStreak) day streak")
                                }
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .accessibilityElement(children: .combine)
                            }

                            Text("\(progress.completed)/\(progress.target) \(habit.unitName) \(habit.periodLabel)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(habit.isOverBudget ? habit.kind.accentColor : .secondary)
                        }
                    }

                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Edit this habit")

            HStack(spacing: 10) {
                Button(action: onUndo) {
                    Image(systemName: "minus.circle")
                        .font(.title2)
                        .foregroundStyle(progress.completed > 0 ? habit.kind.accentColor : Color.secondary.opacity(0.4))
                }
                .buttonStyle(.plain)
                .disabled(progress.completed == 0)
                .accessibilityLabel("Undo check-in")

                Text("\(progress.completed)")
                    .font(.body.monospacedDigit().weight(.semibold))
                    .frame(minWidth: 16)
                    .contentTransition(.numericText())
                    .accessibilityLabel("\(progress.completed) \(habit.periodLabel)")

                // Tap adds the habit's step amount; long-press offers a custom amount.
                Menu {
                    Button("Log a different amount…", systemImage: "number", action: onCustomAmount)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(canCheckIn ? habit.kind.accentColor : Color.secondary.opacity(0.4))
                } primaryAction: {
                    onCheckIn()
                }
                .menuIndicator(.hidden)
                .buttonStyle(.plain)
                .disabled(!canCheckIn)
                .accessibilityLabel("Add \(habit.stepAmount) \(habit.unitName)")
            }
            .animation(.snappy, value: progress.completed)
        }
        .padding(.vertical, 4)
        .listRowBackground(habit.kind.tintBackground)
    }
}

#Preview {
    HabitListView()
        .modelContainer(for: [Habit.self, HabitCheckIn.self, HabitGroup.self], inMemory: true)
}
