import Foundation

nonisolated struct NormalizedPoint: Hashable, Sendable {
    let x: Double
    let y: Double
}

nonisolated struct StrokeTemplate: Identifiable, Hashable, Sendable {
    static let generatedGuidance = "Follow the numbered guide from its start to its finish."

    let id: Int
    let points: [NormalizedPoint]
    let hint: String
}

nonisolated struct GoalAffinity: Hashable, Sendable {
    let jlpt: Double
    let manga: Double
    let travel: Double

    func score(for goal: LearningGoal) -> Double {
        switch goal {
        case .jlpt: jlpt
        case .manga: manga
        case .travel: travel
        }
    }
}

nonisolated enum LearningGoal: String, CaseIterable, Identifiable, Hashable, Sendable {
    case jlpt
    case manga
    case travel

    var id: String { rawValue }

    var title: String {
        switch self {
        case .jlpt: "Pass the JLPT"
        case .manga: "Read manga"
        case .travel: "Explore Japan"
        }
    }

    var subtitle: String {
        switch self {
        case .jlpt: "Build recognition and test-ready reading."
        case .manga: "Follow dialogue, action, emotion, and scenes."
        case .travel: "Read signs, food, stations, and everyday places."
        }
    }

    var symbol: String {
        switch self {
        case .jlpt: "text.book.closed.fill"
        case .manga: "bubble.left.and.bubble.right.fill"
        case .travel: "tram.fill"
        }
    }

    var routeLabel: String {
        switch self {
        case .jlpt: "JLPT route"
        case .manga: "Manga route"
        case .travel: "Japan route"
        }
    }

    var selectionReason: String {
        switch self {
        case .jlpt: "JLPT priority"
        case .manga: "Manga priority"
        case .travel: "Japan priority"
        }
    }
}

nonisolated enum WritingPracticeMode: Equatable, Sendable {
    case guided
    case recall

    static func mode(for writingMastery: Double) -> WritingPracticeMode {
        writingMastery >= 0.45 ? .recall : .guided
    }
}

nonisolated struct KanjiLesson: Identifiable, Hashable, Sendable {
    let id: String
    let kanji: String
    let meaning: String
    let primaryReading: String
    let missionTitle: String
    let missionPrompt: String
    let audioWord: String
    let audioReading: String
    let audioHint: String
    let compoundNote: String
    let context: String
    let contextTranslation: String
    let meaningQuestion: String
    let successExplanation: String
    let correctionExplanation: String
    let district: String
    let jlptBand: String
    let affinity: GoalAffinity
    let strokes: [StrokeTemplate]
    let audioChoices: [String]
    let meaningChoices: [String]
}

nonisolated struct PassportEntry: Identifiable, Hashable, Sendable {
    let id: String
    let kanji: String
    let meaning: String
    let reading: String
    let mastery: Double
    let isUnlocked: Bool
}
