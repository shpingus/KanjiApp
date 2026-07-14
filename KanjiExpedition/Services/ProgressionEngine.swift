import Foundation

nonisolated struct LessonReward: Equatable, Sendable {
    let xp: Int
    let masteryGain: Double
    let reviewIntervalDays: Int

    static let preview = LessonReward(xp: 118, masteryGain: 0.18, reviewIntervalDays: 2)
}

enum ProgressionEngine {
    nonisolated static func reward(
        audioCorrect: Bool,
        drawingScore: Double,
        meaningCorrect: Bool,
        usedGuide: Bool
    ) -> LessonReward {
        let base = 70
        let audio = audioCorrect ? 24 : 10
        let meaning = meaningCorrect ? 24 : 10
        let drawing = Int(max(0, min(1, drawingScore)) * 42)
        let guideAdjustment = usedGuide ? -8 : 0
        let xp = max(base, base + audio + meaning + drawing + guideAdjustment)

        let accuracy = ((audioCorrect ? 1.0 : 0.55) + max(0, min(1, drawingScore)) + (meaningCorrect ? 1.0 : 0.55)) / 3
        let masteryGain = max(0.08, accuracy * (usedGuide ? 0.15 : 0.22))
        let reviewIntervalDays: Int
        if accuracy >= 0.88 && !usedGuide {
            reviewIntervalDays = 4
        } else if accuracy >= 0.68 {
            reviewIntervalDays = 2
        } else {
            reviewIntervalDays = 1
        }
        return LessonReward(xp: xp, masteryGain: masteryGain, reviewIntervalDays: reviewIntervalDays)
    }

    nonisolated static func advancedMastery(current: Double, performance: Double, ceiling: Double = 1) -> Double {
        let boundedPerformance = max(0, min(1, performance))
        let gain = (1 - current) * (0.08 + boundedPerformance * 0.18)
        return min(ceiling, current + gain)
    }

    nonisolated static func advancedWritingMastery(
        current: Double,
        result: WritingPracticeResult
    ) -> Double {
        guard !result.usedGuide,
              result.failedStrokeAttempts < 2,
              result.score >= 0.72 else {
            return current
        }
        return advancedMastery(current: current, performance: result.score)
    }

    nonisolated static func nextWritingRecoveryTier(
        previousTier: Int,
        result: WritingPracticeResult
    ) -> Int {
        if result.failedStrokeAttempts >= 2 || result.usedAssistedCompletion {
            return 1
        }
        if result.score >= 0.85 {
            return 0
        }
        return min(1, max(0, previousTier))
    }

    nonisolated static func nextReviewDate(from now: Date, intervalDays: Int) -> Date {
        Calendar(identifier: .gregorian).date(byAdding: .day, value: max(1, intervalDays), to: now) ?? now
    }
}
