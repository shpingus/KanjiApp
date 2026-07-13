import XCTest
@testable import KanjiExpedition

final class KanjiCatalogTests: XCTestCase {
    func testCatalogIdentifiersAndAnswersAreValid() {
        let lessons = KanjiCatalog.stationDistrict

        XCTAssertEqual(Set(lessons.map(\.id)).count, lessons.count)
        for lesson in lessons {
            XCTAssertTrue(lesson.audioChoices.contains(lesson.audioReading), lesson.id)
            XCTAssertTrue(lesson.meaningChoices.contains(lesson.meaning), lesson.id)
            XCTAssertEqual(lesson.strokes.map(\.id), Array(1...lesson.strokes.count), lesson.id)
        }
    }

    func testStrokeCountsMatchValidatedSourceData() {
        let expected = [
            "日": 4,
            "人": 2,
            "入": 2,
            "出": 5,
            "本": 5,
            "山": 3,
            "川": 3,
            "行": 6,
            "口": 3,
            "駅": 14,
            "車": 7,
            "電": 13,
            "東": 8,
            "西": 6,
            "円": 4,
            "時": 10,
        ]

        XCTAssertEqual(expected.count, KanjiCatalog.stationDistrict.count)
        for lesson in KanjiCatalog.stationDistrict {
            XCTAssertEqual(lesson.strokes.count, expected[lesson.kanji], lesson.kanji)
        }
    }

    func testStrokeCoordinatesStayInsideTheNormalizedCanvas() {
        for lesson in KanjiCatalog.stationDistrict {
            for stroke in lesson.strokes {
                XCTAssertGreaterThanOrEqual(stroke.points.count, 2, lesson.id)
                for point in stroke.points {
                    XCTAssertTrue((0...1).contains(point.x), lesson.id)
                    XCTAssertTrue((0...1).contains(point.y), lesson.id)
                }
            }
        }
    }
}
