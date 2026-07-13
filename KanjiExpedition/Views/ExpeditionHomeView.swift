import SwiftUI

struct ExpeditionHomeView: View {
    @Environment(AppModel.self) private var appModel
    let player: PlayerProgress
    let masteries: [KanjiMastery]

    private var selection: LessonSelection {
        LessonSelector.select(
            lessons: KanjiCatalog.stationDistrict,
            masteries: masteries.map(\.snapshot),
            goal: player.learningGoal ?? .travel
        ) ?? LessonSelection(lesson: .day, reason: .goalPath(.travel))
    }

    private var completedMasteries: [KanjiMastery] {
        masteries.filter { $0.totalAttempts > 0 }
    }

    private var readableKanji: [String] {
        let knownIDs = Set(completedMasteries.map(\.kanjiID))
        let glyphs = KanjiCatalog.stationDistrict
            .filter { knownIDs.contains($0.id) }
            .prefix(4)
            .map(\.kanji)
        return Array(glyphs)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                levelRail
                startPanel
                DailyRouteMap(masteries: masteries, currentLessonID: selection.lesson.id)
                ComprehensionReveal(
                    progress: player.districtProgress,
                    readableKanji: readableKanji,
                    readableCount: completedMasteries.count
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                SectionEyebrow(text: "Station District · Day \(max(1, player.completedLessons + 1))")
                Text("Good afternoon")
                    .font(.system(.largeTitle, design: .serif, weight: .bold))
                    .foregroundStyle(ExpeditionTheme.ink)
                Text("Your next route is ready.")
                    .foregroundStyle(ExpeditionTheme.inkSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 7) {
                StatPill(symbol: "flame.fill", text: "\(player.streak) days")
                StatPill(symbol: "seal.fill", text: "Level \(player.level)")
            }
        }
    }

    private var levelRail: some View {
        VStack(spacing: 8) {
            HStack {
                Text("FIELD LEVEL \(player.level)")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                Spacer()
                Text("\(player.xpWithinLevel) / 250 XP")
                    .font(.caption.monospacedDigit())
            }
            .foregroundStyle(ExpeditionTheme.inkTertiary)
            ThinProgressBar(progress: player.levelProgress)
        }
    }

    private var startPanel: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(selection.reason.title, systemImage: selection.reason.symbol)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(ExpeditionTheme.vermilion)
                    Text(selection.lesson.missionTitle)
                        .font(.system(.title2, design: .serif, weight: .bold))
                        .foregroundStyle(ExpeditionTheme.ink)
                    JapaneseInlineAudioText(text: selection.lesson.missionPrompt)
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.inkSecondary)
                }
                Spacer()
                JapaneseAudioButton(text: selection.lesson.kanji) {
                    VStack(spacing: 2) {
                        Text(selection.lesson.kanji)
                            .font(.system(size: 54, weight: .medium, design: .serif))
                        JapaneseAudioIndicator(text: selection.lesson.kanji)
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(ExpeditionTheme.vermilion)
                }
            }
            HStack(spacing: 8) {
                StatPill(symbol: "clock", text: "\(max(4, selection.lesson.strokes.count + 2)) min")
                StatPill(symbol: "speaker.wave.2.fill", text: "Audio")
                StatPill(symbol: "pencil.and.scribble", text: "\(selection.lesson.strokes.count) strokes")
            }
            Button("Begin expedition", systemImage: "arrow.right") {
                appModel.begin(selection.lesson)
            }
            .buttonStyle(VermilionButtonStyle())
        }
        .inkCard()
    }
}

private struct DailyRouteMap: View {
    let masteries: [KanjiMastery]
    let currentLessonID: String

    private var studiedIDs: Set<String> {
        Set(masteries.filter { $0.totalAttempts > 0 }.map(\.kanjiID))
    }

    private var completedCount: Int {
        KanjiCatalog.stationDistrict.filter { studiedIDs.contains($0.id) }.count
    }

    private var routeLessons: [KanjiLesson] {
        let catalog = KanjiCatalog.stationDistrict
        let currentIndex = catalog.firstIndex(where: { $0.id == currentLessonID }) ?? 0
        let start = min(max(0, currentIndex - 1), max(0, catalog.count - 4))
        return Array(catalog[start..<min(start + 4, catalog.count)])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    SectionEyebrow(text: "Daily route")
                    Text("From symbols to meaning")
                        .font(.system(.title3, design: .serif, weight: .bold))
                }
                Spacer()
                Text("\(completedCount) of \(KanjiCatalog.stationDistrict.count)")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.inkTertiary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    routeLine(in: proxy.size)
                    routeNode(at: 0)
                        .position(x: proxy.size.width * 0.13, y: 112)
                    routeNode(at: 1)
                        .position(x: proxy.size.width * 0.39, y: 62)
                    routeNode(at: 2)
                        .position(x: proxy.size.width * 0.66, y: 120)
                    routeNode(at: 3)
                        .position(x: proxy.size.width * 0.89, y: 68)
                }
            }
            .frame(height: 205)
        }
        .inkCard()
    }

    private func routeNode(at index: Int) -> RouteNode {
        let lesson = routeLessons[index]
        let shortMeaning = lesson.meaning.components(separatedBy: " · ").first ?? lesson.meaning
        let shortReading = lesson.primaryReading.components(separatedBy: " · ").first ?? lesson.primaryReading
        return RouteNode(
            number: index + 1,
            title: shortMeaning.capitalized,
            subtitle: "\(lesson.kanji) · \(shortReading)",
            state: state(for: lesson.id)
        )
    }

    private func state(for lessonID: String) -> RouteNode.State {
        if studiedIDs.contains(lessonID) { return .complete }
        if currentLessonID == lessonID { return .current }
        return .locked
    }

    private func routeLine(in size: CGSize) -> some View {
        Path { path in
            path.move(to: CGPoint(x: size.width * 0.13, y: 112))
            path.addCurve(
                to: CGPoint(x: size.width * 0.39, y: 62),
                control1: CGPoint(x: size.width * 0.20, y: 110),
                control2: CGPoint(x: size.width * 0.30, y: 58)
            )
            path.addCurve(
                to: CGPoint(x: size.width * 0.66, y: 120),
                control1: CGPoint(x: size.width * 0.48, y: 58),
                control2: CGPoint(x: size.width * 0.56, y: 120)
            )
            path.addCurve(
                to: CGPoint(x: size.width * 0.89, y: 68),
                control1: CGPoint(x: size.width * 0.74, y: 120),
                control2: CGPoint(x: size.width * 0.82, y: 72)
            )
        }
        .stroke(ExpeditionTheme.indigoSoft, style: .init(lineWidth: 3, lineCap: .round, dash: [7, 8]))
    }
}

#Preview {
    ExpeditionHomeView(player: PlayerProgress(), masteries: [])
        .environment(AppModel())
        .environment(AudioCoach())
        .background(PaperBackground())
}
