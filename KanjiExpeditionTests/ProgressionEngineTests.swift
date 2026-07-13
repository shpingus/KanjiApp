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
}
