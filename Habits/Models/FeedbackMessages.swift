import Foundation

enum FeedbackMessages {
    static let kudos = [
        "Nice work! 🎉",
        "You showed up today 💪",
        "That's the way! Keep it going 🔥",
        "Another one in the bank 🏆",
        "Consistency looks good on you ✨",
        "Crushing it!",
        "Small steps, big wins 🚀",
    ]

    static let encouragement = [
        "You can do it — reset and refocus 💪",
        "One slip doesn't erase your progress. Buck up!",
        "Chin up. Your next rep starts now.",
        "You've bounced back before. You will again.",
        "Not your best, but not your last. Keep going.",
        "Shake it off — your goal is still within reach.",
    ]

    static func message(for kind: HabitKind) -> String {
        switch kind {
        case .good: kudos.randomElement() ?? "Nice work!"
        case .bad: encouragement.randomElement() ?? "You've got this."
        }
    }

    private static let reminderTemplates = [
        "Time to %@ — you've got this!",
        "Quick nudge: %@ is waiting for you today.",
        "Don't forget %@ 🎯",
        "A reminder to %@ — small steps add up.",
    ]

    static func reminder(for habitName: String) -> String {
        let template = reminderTemplates.randomElement() ?? "Time for %@!"
        return String(format: template, habitName)
    }
}
