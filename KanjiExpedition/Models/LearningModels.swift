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

nonisolated enum WritingExperience: String, CaseIterable, Identifiable, Hashable, Sendable {
    case newToKanji
    case recognizesSome
    case writesFamiliarKanji

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newToKanji: "I’m new to kanji"
        case .recognizesSome: "I recognize some"
        case .writesFamiliarKanji: "I can write familiar kanji"
        }
    }

    var subtitle: String {
        switch self {
        case .newToKanji: "Start with full stroke guides."
        case .recognizesSome: "Start with part of each stroke."
        case .writesFamiliarKanji: "Start from stroke start points."
        }
    }

    var symbol: String {
        switch self {
        case .newToKanji: "leaf.fill"
        case .recognizesSome: "character.book.closed.fill"
        case .writesFamiliarKanji: "pencil.and.scribble"
        }
    }

    var initialPracticeMode: WritingPracticeMode {
        switch self {
        case .newToKanji: .fullStroke
        case .recognizesSome: .partialStroke
        case .writesFamiliarKanji: .startPoint
        }
    }
}

nonisolated enum WritingPracticeMode: Int, Equatable, Sendable {
    case fullStroke
    case partialStroke
    case startPoint
    case recall

    static func mode(for writingMastery: Double) -> WritingPracticeMode {
        switch max(0, min(1, writingMastery)) {
        case ..<0.25: .fullStroke
        case ..<0.50: .partialStroke
        case ..<0.75: .startPoint
        default: .recall
        }
    }

    static func mode(
        for writingMastery: Double?,
        initialExperience: WritingExperience,
        recoveryTier: Int = 0
    ) -> WritingPracticeMode {
        let baseMode = writingMastery.map { Self.mode(for: $0) } ?? initialExperience.initialPracticeMode
        return baseMode.eased(by: recoveryTier)
    }

    func eased(by recoveryTier: Int) -> WritingPracticeMode {
        guard recoveryTier > 0 else { return self }
        return WritingPracticeMode(rawValue: max(Self.fullStroke.rawValue, rawValue - 1)) ?? .fullStroke
    }

    var eyebrow: String {
        switch self {
        case .fullStroke: "Guided ink"
        case .partialStroke: "Partial ink"
        case .startPoint: "Start-point ink"
        case .recall: "Recall ink"
        }
    }

    var accessibilityDescription: String {
        switch self {
        case .fullStroke: "full stroke guide"
        case .partialStroke: "partial stroke guide"
        case .startPoint: "stroke start point guide"
        case .recall: "no visual stroke guide"
        }
    }
}

nonisolated struct WritingPracticeResult: Equatable, Sendable {
    let score: Double
    let usedGuide: Bool
    let usedAssistedCompletion: Bool
    let failedStrokeAttempts: Int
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
