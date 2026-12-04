import Foundation

enum HabitLabelStyle: String, CaseIterable, Identifiable, Codable {
    case buildBreak
    case keepGrowingLetGo
    case winsWatchouts
    case buildingBreaking
    case doMoreDoLess
    case boostsSlips
    case levelUpLevelDown

    var id: String { rawValue }

    /// Labels used for the list section headers.
    var sectionLabels: (good: String, bad: String) {
        switch self {
        case .buildBreak: ("Habits to Build", "Habits to Break")
        case .keepGrowingLetGo: ("Keep Growing", "Let Go")
        case .winsWatchouts: ("Wins", "Watch-outs")
        case .buildingBreaking: ("Building", "Breaking")
        case .doMoreDoLess: ("Do More", "Do Less")
        case .boostsSlips: ("Boosts", "Slips")
        case .levelUpLevelDown: ("Level Up", "Level Down")
        }
    }

    /// Shorter labels for compact spots like the habit-type picker.
    var shortLabels: (good: String, bad: String) {
        switch self {
        case .buildBreak: ("Build", "Break")
        default: sectionLabels
        }
    }

    func sectionTitle(for kind: HabitKind) -> String {
        kind == .good ? sectionLabels.good : sectionLabels.bad
    }

    func shortTitle(for kind: HabitKind) -> String {
        kind == .good ? shortLabels.good : shortLabels.bad
    }
}

extension HabitLabelStyle {
    static let storageKey = "habitLabelStyle"
}
