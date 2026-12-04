import SwiftUI
import SwiftData

struct HabitListView: View {
    @Query(sort: \Habit.createdAt) private var habits: [Habit]
    @Environment(\.modelContext) private var modelContext
    @AppStorage(HabitLabelStyle.storageKey) private var labelStyleRaw = HabitLabelStyle.buildBreak.rawValue

    @State private var isPresentingAddHabit = false
    @State private var isPresentingLabelSettings = false
    @State private var editingHabit: Habit?
    @State private var feedback: FeedbackToast?
    @State private var habitPendingDeletion: Habit?
    @State private var customAmountHabit: Habit?
    @State private var customAmountText = ""

    private var labelStyle: HabitLabelStyle { HabitLabelStyle(rawValue: labelStyleRaw) ?? .buildBreak }
    private var goodHabits: [Habit] { habits.filter { $0.kind == .good } }
    private var badHabits: [Habit] { habits.filter { $0.kind == .bad } }

    var body: some View {
        NavigationStack {
            List {
                if !goodHabits.isEmpty {
                    Section(labelStyle.sectionTitle(for: .good)) {
                        ForEach(goodHabits) { habit in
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
                        .onDelete { confirmDelete(goodHabits, at: $0) }
                    }
                }

                if !badHabits.isEmpty {
                    Section(labelStyle.sectionTitle(for: .bad)) {
                        ForEach(badHabits) { habit in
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
                        .onDelete { confirmDelete(badHabits, at: $0) }
                    }
                }

                if habits.isEmpty {
                    ContentUnavailableView(
                        "No Habits Yet",
                        systemImage: "checkmark.circle",
                        description: Text("Tap + to add your first good or bad habit.")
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
                    Button {
                        isPresentingAddHabit = true
                    } label: {
                        Image(systemName: "plus")
                    }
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
            .sheet(isPresented: $isPresentingAddHabit) {
                HabitEditorView()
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
                                Label("\(habit.currentStreak) day streak", systemImage: "flame.fill")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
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
        .modelContainer(for: [Habit.self, HabitCheckIn.self], inMemory: true)
}
