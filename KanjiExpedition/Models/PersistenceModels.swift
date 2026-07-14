import Foundation
import SwiftData

@Model
final class PlayerProgress {
    @Attribute(.unique) var profileID: String
    var xp: Int
    var streak: Int
    var completedLessons: Int
    var learnedKanji: Int
    var districtProgress: Double
    var jlptWeight: Double
    var mangaWeight: Double
    var travelWeight: Double
    var learningGoalID: String?
    var writingExperienceID: String?
    var lastStudyDate: Date?

    init(
        profileID: String = "main",
        xp: Int = 0,
        streak: Int = 0,
        completedLessons: Int = 0,
        learnedKanji: Int = 0,
        districtProgress: Double = 0,
        jlptWeight: Double = 0.72,
        mangaWeight: Double = 0.56,
        travelWeight: Double = 0.84,
        learningGoalID: String? = nil,
        writingExperienceID: String? = nil,
        lastStudyDate: Date? = nil
    ) {
        self.profileID = profileID
        self.xp = xp
        self.streak = streak
        self.completedLessons = completedLessons
        self.learnedKanji = learnedKanji
        self.districtProgress = districtProgress
        self.jlptWeight = jlptWeight
        self.mangaWeight = mangaWeight
        self.travelWeight = travelWeight
        self.learningGoalID = learningGoalID
        self.writingExperienceID = writingExperienceID
        self.lastStudyDate = lastStudyDate
    }

    var level: Int { max(1, xp / 250 + 1) }
    var xpWithinLevel: Int { xp % 250 }
    var levelProgress: Double { Double(xpWithinLevel) / 250.0 }

    var learningGoal: LearningGoal? {
        learningGoalID.flatMap(LearningGoal.init(rawValue:))
    }

    var writingExperience: WritingExperience? {
        writingExperienceID.flatMap(WritingExperience.init(rawValue:))
    }

    var initialWritingExperience: WritingExperience {
        writingExperience ?? .newToKanji
    }

    func setLearningGoal(_ goal: LearningGoal) {
        learningGoalID = goal.rawValue
        switch goal {
        case .jlpt:
            jlptWeight = 1.0
            mangaWeight = 0.35
            travelWeight = 0.45
        case .manga:
            jlptWeight = 0.45
            mangaWeight = 1.0
            travelWeight = 0.40
        case .travel:
            jlptWeight = 0.45
            mangaWeight = 0.35
            travelWeight = 1.0
        }
    }

    func completeOnboarding(goal: LearningGoal, writingExperience: WritingExperience) {
        setLearningGoal(goal)
        writingExperienceID = writingExperience.rawValue
    }
}

@Model
final class KanjiMastery {
    @Attribute(.unique) var kanjiID: String
    var recognition: Double
    var audio: Double
    var writing: Double
    var context: Double
    var nextReview: Date
    var totalAttempts: Int
    var writingRecoveryTier: Int?

    init(
        kanjiID: String,
        recognition: Double = 0,
        audio: Double = 0,
        writing: Double = 0,
        context: Double = 0,
        nextReview: Date = .now,
        totalAttempts: Int = 0,
        writingRecoveryTier: Int? = 0
    ) {
        self.kanjiID = kanjiID
        self.recognition = recognition
        self.audio = audio
        self.writing = writing
        self.context = context
        self.nextReview = nextReview
        self.totalAttempts = totalAttempts
        self.writingRecoveryTier = writingRecoveryTier
    }

    var average: Double { (recognition + audio + writing + context) / 4 }
    var boundedWritingRecoveryTier: Int { min(1, max(0, writingRecoveryTier ?? 0)) }
}

@Model
final class PracticeAttempt {
    @Attribute(.unique) var attemptID: UUID
    var kanjiID: String
    var kind: String
    var score: Double
    var usedGuide: Bool
    var createdAt: Date

    init(kanjiID: String, kind: String, score: Double, usedGuide: Bool) {
        self.attemptID = UUID()
        self.kanjiID = kanjiID
        self.kind = kind
        self.score = score
        self.usedGuide = usedGuide
        self.createdAt = .now
    }
}
