import XCTest
@testable import KanjiExpedition

final class WritingPracticeModeTests: XCTestCase {
    func testPerKanjiMasteryProgressivelyRemovesVisualHelp() {
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.24), .fullStroke)
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.25), .partialStroke)
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.50), .startPoint)
        XCTAssertEqual(WritingPracticeMode.mode(for: 0.75), .recall)
    }

    func testUnseenKanjiUsesTheOnboardingAssessment() {
        XCTAssertEqual(
            WritingPracticeMode.mode(for: nil, initialExperience: .newToKanji),
            .fullStroke
        )
        XCTAssertEqual(
            WritingPracticeMode.mode(for: nil, initialExperience: .recognizesSome),
            .partialStroke
        )
        XCTAssertEqual(
            WritingPracticeMode.mode(for: nil, initialExperience: .writesFamiliarKanji),
            .startPoint
        )
    }

    func testPerKanjiEvidenceWinsOverTheInitialAssessment() {
        XCTAssertEqual(
            WritingPracticeMode.mode(for: 0.1, initialExperience: .writesFamiliarKanji),
            .fullStroke
        )
    }

    func testRecoveryOnlyEasesOneTierEvenAfterSeveralMistakes() {
        XCTAssertEqual(
            WritingPracticeMode.mode(for: 0.92, initialExperience: .newToKanji, recoveryTier: 1),
            .startPoint
        )
        XCTAssertEqual(
            WritingPracticeMode.mode(for: 0.92, initialExperience: .newToKanji, recoveryTier: 5),
            .startPoint
        )
    }
}
