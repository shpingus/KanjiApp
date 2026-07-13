import XCTest
@testable import KanjiExpedition

final class WritingPracticeModeTests: XCTestCase {
    func testNewWritingUsesTheGuidedMode() {
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.44), .guided)
    }

    func testEstablishedWritingMovesToRecallMode() {
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.45), .recall)
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.92), .recall)
    }
}
