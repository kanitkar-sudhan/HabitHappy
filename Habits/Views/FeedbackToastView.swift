import SwiftUI

struct FeedbackToast: Identifiable, Equatable {
    let id = UUID()
    let kind: HabitKind
    let message: String
}

struct FeedbackToastView: View {
    let toast: FeedbackToast

    var body: some View {
        Label(toast.message, systemImage: toast.kind.toastIcon)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(toast.kind.gradient, in: Capsule())
            .shadow(radius: 8, y: 4)
            .padding(.horizontal, 24)
    }
}
