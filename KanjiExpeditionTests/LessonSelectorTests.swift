import Foundation
import XCTest
@testable import KanjiExpedition

final class LessonSelectorTests: XCTestCase {
    func testDueReviewWinsOverNewMaterial() throws {
        let now = Date(timeIntervalSince1970: 10_000)
        let due = MasterySnapshot(
            kanjiID: KanjiCatalog.person.id,
            average: 0.42,
            nextReview: now.addingTimeInterval(-60),
            totalAttempts: 3
        )

        let selection = try XCTUnwrap(
            LessonSelector.select(
                lessons: KanjiCatalog.stationDistrict,
                masteries: [due],
                goal: .travel,
                now: now
            )
        )

        XCTAssertEqual(selection.lesson.id, KanjiCatalog.person.id)
        XCTAssertEqual(selection.reason, .dueReview)
    }

    func testNewMaterialExplainsTheDominantGoal() throws {
        let selection = try XCTUnwrap(
            LessonSelector.select(
                lessons: KanjiCatalog.stationDistrict,
                masteries: [],
                goal: .manga
            )
        )

        XCTAssertEqual(selection.reason, .goalPath(.manga))
    }

    func testFinishedCatalogTargetsWeakestMastery() throws {
        let future = Date.now.addingTimeInterval(86_400)
        let masteries = KanjiCatalog.stationDistrict.enumerated().map { index, lesson in
            MasterySnapshot(
                kanjiID: lesson.id,
                average: index == 3 ? 0.18 : 0.72,
                nextReview: future,
                totalAttempts: 3
            )
        }

        let selection = try XCTUnwrap(
            LessonSelector.select(
                lessons: KanjiCatalog.stationDistrict,
                masteries: masteries,
                goal: .jlpt
            )
        )

        XCTAssertEqual(selection.lesson.id, KanjiCatalog.stationDistrict[3].id)
        XCTAssertEqual(selection.reason, .strengthenWeakness)
    }
}
