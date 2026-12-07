import SwiftUI

struct LabelStyleSettingsView: View {
    @AppStorage(HabitLabelStyle.storageKey) private var labelStyleRaw = HabitLabelStyle.buildBreak.rawValue
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(HabitLabelStyle.allCases) { style in
                        Button {
                            labelStyleRaw = style.rawValue
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(style.sectionLabels.good)
                                        .foregroundStyle(HabitKind.good.accentColor)
                                    Text(style.sectionLabels.bad)
                                        .foregroundStyle(HabitKind.bad.accentColor)
                                }
                                .font(.body)

                                Spacer()

                                if style.rawValue == labelStyleRaw {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.tint)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } footer: {
                    Text("Choose how good and bad habits are labeled, e.g. on the habit type picker and group progress bars.")
                }
            }
            .navigationTitle("Habit Labels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    LabelStyleSettingsView()
}
