import XCTest
@testable import KanjiExpedition

@MainActor
final class PlayerRouteTests: XCTestCase {
    func testSelectingOneRoutePersistsAConcreteGoal() {
        let player = PlayerProgress()

        player.setLearningGoal(.manga)

        XCTAssertEqual(player.learningGoal, .manga)
        XCTAssertEqual(player.learningGoalID, LearningGoal.manga.rawValue)
        XCTAssertGreaterThan(player.mangaWeight, player.jlptWeight)
        XCTAssertGreaterThan(player.mangaWeight, player.travelWeight)
    }
}
