import SwiftUI

extension HabitKind {
    /// Calming teal-green for good habits; warning red-orange for bad habits.
    var accentColor: Color {
        switch self {
        case .good: Color(red: 0.16, green: 0.58, blue: 0.51)
        case .bad: Color(red: 0.80, green: 0.24, blue: 0.20)
        }
    }

    var tintBackground: Color {
        accentColor.opacity(0.12)
    }

    var gradient: LinearGradient {
        switch self {
        case .good:
            LinearGradient(
                colors: [Color(red: 0.24, green: 0.68, blue: 0.58), Color(red: 0.12, green: 0.48, blue: 0.44)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .bad:
            LinearGradient(
                colors: [Color(red: 0.87, green: 0.35, blue: 0.24), Color(red: 0.68, green: 0.14, blue: 0.14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var toastIcon: String {
        switch self {
        case .good: "star.fill"
        case .bad: "arrow.up.heart.fill"
        }
    }

    var checkIconName: String {
        switch self {
        case .good: "checkmark.circle.fill"
        case .bad: "flame.circle.fill"
        }
    }
}
