import XCTest
@testable import KanjiExpedition

final class ProgressionEngineTests: XCTestCase {
    func testIndependentPerformanceEarnsMoreThanGuidedPerformance() {
        let independent = ProgressionEngine.reward(
            audioCorrect: true,
            drawingScore: 0.92,
            meaningCorrect: true,
            usedGuide: false
        )
        let guided = ProgressionEngine.reward(
            audioCorrect: true,
            drawingScore: 0.62,
            meaningCorrect: true,
            usedGuide: true
        )

        XCTAssertGreaterThan(independent.xp, guided.xp)
        XCTAssertGreaterThan(independent.masteryGain, guided.masteryGain)
    }

    func testMasteryGrowthSlowsNearCeiling() {
        let early = ProgressionEngine.advancedMastery(current: 0.1, performance: 1)
        let late = ProgressionEngine.advancedMastery(current: 0.9, performance: 1)

        XCTAssertGreaterThan(early - 0.1, late - 0.9)
        XCTAssertLessThanOrEqual(late, 1)
    }

    func testIndependentAccuracyEarnsLongerSpacing() {
        let strong = ProgressionEngine.reward(
            audioCorrect: true,
            drawingScore: 0.95,
            meaningCorrect: true,
            usedGuide: false
        )
        let supported = ProgressionEngine.reward(
            audioCorrect: false,
            drawingScore: 0.62,
            meaningCorrect: true,
            usedGuide: true
        )

        XCTAssertGreaterThan(strong.reviewIntervalDays, supported.reviewIntervalDays)
    }

    func testRepeatedWritingMistakesPersistOneRecoveryTier() {
        let result = WritingPracticeResult(
            score: 0.58,
            usedGuide: false,
            usedAssistedCompletion: false,
            failedStrokeAttempts: 2
        )

        XCTAssertEqual(
            ProgressionEngine.nextWritingRecoveryTier(previousTier: 0, result: result),
            1
        )
    }

    func testStrongIndependentWritingClearsTheRecoveryTier() {
        let result = WritingPracticeResult(
            score: 0.91,
            usedGuide: false,
            usedAssistedCompletion: false,
            failedStrokeAttempts: 0
        )

        XCTAssertEqual(
            ProgressionEngine.nextWritingRecoveryTier(previousTier: 1, result: result),
            0
        )
    }

    func testGuidedWritingDoesNotInflateMasteryOrTriggerRecoveryOnItsOwn() {
        let result = WritingPracticeResult(
            score: 0.96,
            usedGuide: true,
            usedAssistedCompletion: false,
            failedStrokeAttempts: 0
        )

        XCTAssertEqual(ProgressionEngine.advancedWritingMastery(current: 0.62, result: result), 0.62)
        XCTAssertEqual(
            ProgressionEngine.nextWritingRecoveryTier(previousTier: 0, result: result),
            0
        )
    }

    func testStrongIndependentWritingRaisesMastery() {
        let result = WritingPracticeResult(
            score: 0.91,
            usedGuide: false,
            usedAssistedCompletion: false,
            failedStrokeAttempts: 0
        )

        XCTAssertGreaterThan(
            ProgressionEngine.advancedWritingMastery(current: 0.35, result: result),
            0.35
        )
    }
}
