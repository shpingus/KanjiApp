import XCTest
@testable import KanjiExpedition

final class OfflineKanjiLibraryTests: XCTestCase {
    func testBundledJoyoLibraryHasEveryExpectedRecord() throws {
        let url = try XCTUnwrap(OfflineKanjiLibrary.bundledLibraryURL())
        let document = try OfflineKanjiLibrary.load(from: url)

        XCTAssertEqual(document.entryCount, OfflineKanjiLibrary.joyoKanjiCount)
        XCTAssertEqual(document.entries.count, OfflineKanjiLibrary.joyoKanjiCount)
        XCTAssertEqual(document.source.name, "KANJIDIC2")

        let characters = Set(document.entries.map(\.character))
        for lesson in KanjiCatalog.stationDistrict {
            XCTAssertTrue(characters.contains(lesson.kanji), lesson.kanji)
        }
    }

    func testPackedStrokeLibraryCoversEveryBundledKanji() throws {
        let url = try XCTUnwrap(OfflineKanjiLibrary.bundledStrokeLibraryURL())
        let library = try OfflineKanjiLibrary.loadStrokeLibrary(from: url)

        XCTAssertEqual(library.schemaVersion, 1)
        XCTAssertEqual(library.entryCount, OfflineKanjiLibrary.joyoKanjiCount)
        XCTAssertEqual(library.totalStrokeCount, OfflineKanjiLibrary.totalStrokeCount)
        XCTAssertEqual(library.pointsPerStroke, 32)

        for lesson in KanjiCatalog.stationDistrict {
            let templates = try XCTUnwrap(
                library.templates(for: lesson.kanji, hints: lesson.strokes.map(\.hint)),
                lesson.kanji
            )
            XCTAssertEqual(templates.count, lesson.strokes.count, lesson.kanji)
            XCTAssertEqual(library.strokeCount(for: lesson.kanji), lesson.strokes.count, lesson.kanji)
            XCTAssertTrue(
                templates.allSatisfy { template in
                    template.points.count == library.pointsPerStroke
                        && template.points.allSatisfy { point in
                            (0...1).contains(point.x) && (0...1).contains(point.y)
                        }
                },
                lesson.kanji
            )
        }
    }

    func testDynamicResourceCacheSharesBundledStrokeLibrary() async throws {
        let strokeURL = try XCTUnwrap(OfflineKanjiLibrary.bundledStrokeLibraryURL())
        let resources = BundledLearningResources(
            referenceLibraryURL: nil,
            strokeLibraryURL: strokeURL,
            audioManifestURL: nil
        )
        let day = KanjiCatalog.day
        let person = KanjiCatalog.person

        async let dayTemplates = resources.strokeTemplates(for: day.kanji, hints: day.strokes.map(\.hint))
        async let personTemplates = resources.strokeTemplates(for: person.kanji, hints: person.strokes.map(\.hint))

        let loadedDayTemplates = await dayTemplates
        let loadedPersonTemplates = await personTemplates
        let cachedDayTemplates = await resources.strokeTemplates(for: day.kanji, hints: day.strokes.map(\.hint))

        XCTAssertEqual(loadedDayTemplates?.count, day.strokes.count)
        XCTAssertEqual(loadedPersonTemplates?.count, person.strokes.count)
        XCTAssertEqual(cachedDayTemplates?.count, day.strokes.count)
    }
}
