import XCTest
@testable import KanjiExpedition

final class StrokeEvaluatorTests: XCTestCase {
    func testExactStrokeScoresNearPerfect() {
        let stroke = [
            NormalizedPoint(x: 0.2, y: 0.2),
            NormalizedPoint(x: 0.5, y: 0.2),
            NormalizedPoint(x: 0.8, y: 0.2),
        ]

        XCTAssertGreaterThan(StrokeEvaluator.score(user: stroke, target: stroke), 0.98)
    }

    func testReversedStrokeIsPenalized() {
        let target = [
            NormalizedPoint(x: 0.2, y: 0.2),
            NormalizedPoint(x: 0.8, y: 0.2),
        ]
        let reversed = Array(target.reversed())

        XCTAssertLessThan(StrokeEvaluator.score(user: reversed, target: target), 0.45)
    }

    func testDistantStrokeFails() {
        let target = [
            NormalizedPoint(x: 0.2, y: 0.2),
            NormalizedPoint(x: 0.8, y: 0.2),
        ]
        let distant = [
            NormalizedPoint(x: 0.2, y: 0.8),
            NormalizedPoint(x: 0.8, y: 0.8),
        ]

        XCTAssertLessThan(StrokeEvaluator.score(user: distant, target: target), 0.2)
    }
}

