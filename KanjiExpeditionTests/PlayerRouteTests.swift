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

    func testOnboardingPersistsTheWritingExperience() {
        let player = PlayerProgress()

        player.completeOnboarding(goal: .travel, writingExperience: .recognizesSome)

        XCTAssertEqual(player.learningGoal, .travel)
        XCTAssertEqual(player.writingExperience, .recognizesSome)
        XCTAssertEqual(player.writingExperienceID, WritingExperience.recognizesSome.rawValue)
    }
}
