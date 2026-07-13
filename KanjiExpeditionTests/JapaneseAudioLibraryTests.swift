import XCTest
@testable import KanjiExpedition

final class JapaneseAudioLibraryTests: XCTestCase {
    func testJapaneseTokenizerKeepsSentencesAndSeparatesEmbeddedRuns() throws {
        XCTAssertEqual(JapaneseTextAudio.japaneseRuns(in: "日本へ行く。"), ["日本へ行く。"])
        XCTAssertEqual(
            JapaneseTextAudio.japaneseRuns(in: "入口 combines enter + 口 (opening)."),
            ["入口", "口"]
        )
        XCTAssertEqual(JapaneseTextAudio.japaneseRuns(in: "Listen for に・ほん."), ["に・ほん"])

        let link = try XCTUnwrap(JapaneseTextAudio.link(for: "東京駅"))
        XCTAssertEqual(JapaneseTextAudio.text(from: link), "東京駅")
    }

    func testBundledAudioManifestCoversEveryVisibleJapaneseElement() throws {
        let manifestURL = try XCTUnwrap(JapaneseAudioLibrary.bundledManifestURL())
        let manifest = try JapaneseAudioLibrary.load(from: manifestURL)

        XCTAssertEqual(manifest.locale, "ja-JP")
        XCTAssertFalse(manifest.voice.name.isEmpty)
        XCTAssertEqual(manifest.audit.entryCount, manifest.entries.count)

        for lesson in KanjiCatalog.stationDistrict {
            for text in fullDisplayStrings(for: lesson) {
                XCTAssertNotNil(manifest.entries[text], "Missing full-display audio for \(lesson.id): \(text)")
            }

            for text in allVisibleStrings(for: lesson) {
                for run in JapaneseTextAudio.japaneseRuns(in: text) {
                    XCTAssertNotNil(manifest.entries[run], "Missing inline audio for \(lesson.id): \(run)")
                }
            }
        }
    }

    func testEveryManifestEntryPointsToAValidBundledFile() throws {
        let manifestURL = try XCTUnwrap(JapaneseAudioLibrary.bundledManifestURL())
        let manifest = try JapaneseAudioLibrary.load(from: manifestURL)
        var checkedFiles: Set<String> = []

        for entry in manifest.entries.values where checkedFiles.insert(entry.file).inserted {
            let audioURL = try XCTUnwrap(
                JapaneseAudioLibrary.bundledAudioURL(fileName: entry.file),
                entry.file
            )
            let data = try Data(contentsOf: audioURL)
            XCTAssertEqual(data.count, entry.byteCount, entry.file)
            XCTAssertGreaterThan(data.count, 0, entry.file)
        }

        XCTAssertEqual(
            manifest.audit.totalAudioBytes,
            manifest.entries.values.reduce(0) { $0 + $1.byteCount }
        )
    }

    @MainActor
    func testAudioCoachPlaysADeviceFileThroughCompletion() async {
        let coach = AudioCoach()

        coach.play("駅")

        let didStartPlayback = await waitForPlayback(coach, text: "駅")
        XCTAssertTrue(didStartPlayback)
        XCTAssertNil(coach.lastPlaybackError)
        XCTAssertEqual(coach.lastPlayedText, "駅")
        XCTAssertTrue(coach.isPlaying("駅"))

        try? await Task.sleep(for: .seconds(2))
        XCTAssertFalse(coach.isPlayingAudio)
    }

    @MainActor
    func testAudioCoachCanReplaceAndStopAClipAfterLazyManifestLoading() async {
        let coach = AudioCoach()

        coach.play("駅")
        coach.play("えき")

        let didStartReplacement = await waitForPlayback(coach, text: "えき")
        XCTAssertTrue(didStartReplacement)
        XCTAssertTrue(coach.isPlaying("えき"))
        XCTAssertEqual(coach.lastPlayedText, "えき")
        coach.stop()

        XCTAssertFalse(coach.isPlayingAudio)
        XCTAssertNil(coach.activeText)
        try? await Task.sleep(for: .milliseconds(500))
    }

    @MainActor
    private func waitForPlayback(_ coach: AudioCoach, text: String) async -> Bool {
        for _ in 0..<20 {
            if coach.isPlaying(text) { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    private func fullDisplayStrings(for lesson: KanjiLesson) -> [String] {
        [
            lesson.kanji,
            lesson.primaryReading,
            lesson.audioWord,
            lesson.audioReading,
            lesson.context,
        ] + lesson.audioChoices
    }

    private func allVisibleStrings(for lesson: KanjiLesson) -> [String] {
        [
            lesson.kanji,
            lesson.primaryReading,
            lesson.missionPrompt,
            lesson.audioWord,
            lesson.audioReading,
            lesson.audioHint,
            lesson.compoundNote,
            lesson.context,
            lesson.meaningQuestion,
            lesson.successExplanation,
            lesson.correctionExplanation,
        ] + lesson.audioChoices
    }
}
