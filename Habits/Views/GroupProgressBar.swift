import SwiftUI

/// Diverging bar from −100% to +100%: budget used by bad habits grows left in red,
/// goal progress of good habits grows right in teal.
struct GroupProgressBar: View {
    let score: GroupScore
    let labelStyle: HabitLabelStyle

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { proxy in
                let half = proxy.size.width / 2
                ZStack {
                    Capsule().fill(Color.secondary.opacity(0.15))
                    HStack(spacing: 0) {
                        HStack(spacing: 0) {
                            Spacer(minLength: 0)
                            Rectangle()
                                .fill(HabitKind.bad.accentColor)
                                .frame(width: half * (score.breakUsed ?? 0))
                        }
                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(HabitKind.good.accentColor)
                                .frame(width: half * (score.build ?? 0))
                            Spacer(minLength: 0)
                        }
                    }
                    .clipShape(Capsule())
                    Rectangle()
                        .fill(Color.primary.opacity(0.5))
                        .frame(width: 1.5, height: proxy.size.height + 4)
                }
            }
            .frame(height: 8)

            HStack {
                if let breakUsed = score.breakUsed {
                    HStack(spacing: 3) {
                        if score.isOverBudget {
                            Image(systemName: "exclamationmark.triangle.fill")
                        }
                        Text("\(labelStyle.shortTitle(for: .bad)) \(percent(breakUsed, sign: "−"))")
                    }
                    .foregroundStyle(HabitKind.bad.accentColor)
                }
                Spacer()
                if let build = score.build {
                    Text("\(labelStyle.shortTitle(for: .good)) \(percent(build, sign: "+"))")
                        .foregroundStyle(HabitKind.good.accentColor)
                }
            }
            .font(.caption2.weight(.semibold).monospacedDigit())
        }
        .animation(.snappy, value: score.build)
        .animation(.snappy, value: score.breakUsed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// "40%", or "+40%" / "−40%" with a sign; zero never gets a sign.
    private func percent(_ value: Double, sign: String = "") -> String {
        let rounded = Int((value * 100).rounded())
        return "\(rounded == 0 ? "" : sign)\(rounded)%"
    }

    private var accessibilityText: String {
        var parts: [String] = []
        if let build = score.build { parts.append("Goal progress \(percent(build))") }
        if let breakUsed = score.breakUsed {
            parts.append("Budget used \(percent(breakUsed))\(score.isOverBudget ? ", over budget" : "")")
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    VStack(spacing: 24) {
        GroupProgressBar(score: GroupScore(build: 0.72, breakUsed: 0.4, isOverBudget: false), labelStyle: .buildBreak)
        GroupProgressBar(score: GroupScore(build: 0.3, breakUsed: nil, isOverBudget: false), labelStyle: .buildBreak)
        GroupProgressBar(score: GroupScore(build: nil, breakUsed: 1, isOverBudget: true), labelStyle: .buildBreak)
    }
    .padding()
}
