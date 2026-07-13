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

    var body: some View {
        GeometryReader { proxy in
            let isTight = proxy.size.height < 680
            let isNarrow = proxy.size.width < 400

            VStack(alignment: .leading, spacing: isTight ? 12 : 16) {
                header(isTight: isTight)
                levelRail
                startPanel(isTight: isTight, isNarrow: isNarrow)
                CompactRoutePreview(
                    masteries: masteries,
                    currentLessonID: selection.lesson.id,
                    readableCount: completedMasteries.count
                )
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, isTight ? 10 : 18)
            .padding(.bottom, isTight ? 8 : 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    private func header(isTight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                SectionEyebrow(text: "Station District")
                Spacer()
                Text("DAY \(max(1, player.completedLessons + 1))")
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .tracking(0.9)
                    .foregroundStyle(ExpeditionTheme.textTertiary)
            }

            Text("Good afternoon")
                .font(.system(size: isTight ? 32 : 36, weight: .bold, design: .serif))
                .foregroundStyle(ExpeditionTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Text("Your next route is ready.")
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.textSecondary)
                    Spacer(minLength: 4)
                    journeyStats
                }

                VStack(alignment: .leading, spacing: 7) {
                    Text("Your next route is ready.")
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.textSecondary)
                    journeyStats
                }
            }
        }
    }

    private var journeyStats: some View {
        HStack(spacing: 6) {
            StatPill(symbol: "flame.fill", text: "\(player.streak)d")
            StatPill(symbol: "seal.fill", text: "Lv. \(player.level)")
        }
    }

    private var levelRail: some View {
        VStack(spacing: 7) {
            HStack {
                Text("FIELD LEVEL \(player.level)")
                    .font(.caption2.weight(.bold))
                    .tracking(1.1)
                Spacer()
                Text("\(player.xpWithinLevel) / 250 XP")
                    .font(.caption2.monospacedDigit().weight(.semibold))
            }
            .foregroundStyle(ExpeditionTheme.textTertiary)
            ThinProgressBar(progress: player.levelProgress)
        }
    }

    private func startPanel(isTight: Bool, isNarrow: Bool) -> some View {
        VStack(alignment: .leading, spacing: isTight ? 12 : 16) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(selection.reason.title, systemImage: selection.reason.symbol)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(ExpeditionTheme.vermilion)

                    Text(selection.lesson.missionTitle)
                        .font(.system(.title3, design: .serif, weight: .bold))
                        .foregroundStyle(ExpeditionTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    JapaneseInlineAudioText(text: selection.lesson.missionPrompt)
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                JapaneseAudioButton(text: selection.lesson.kanji) {
                    VStack(spacing: 1) {
                        Text(selection.lesson.kanji)
                            .font(.system(size: isTight ? 48 : 54, weight: .medium, design: .serif))
                        JapaneseAudioIndicator(text: selection.lesson.kanji)
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(ExpeditionTheme.vermilion)
                    .frame(width: isTight ? 66 : 76, height: isTight ? 78 : 88)
                    .background(ExpeditionTheme.insetPaper.opacity(0.62))
                    .overlay { RoundedRectangle(cornerRadius: 16).stroke(ExpeditionTheme.border) }
                    .clipShape(.rect(cornerRadius: 16))
                }
            }

            HStack(spacing: 8) {
                StatPill(symbol: "clock", text: "\(max(4, selection.lesson.strokes.count + 2)) min")
                StatPill(symbol: "pencil.and.scribble", text: "\(selection.lesson.strokes.count) strokes")
                Spacer(minLength: 0)
                if !isNarrow {
                    Text("Tap the sign to hear it")
                        .font(.caption2)
                        .foregroundStyle(ExpeditionTheme.textTertiary)
                }
            }

            Button("Begin expedition", systemImage: "arrow.right") {
                appModel.begin(selection.lesson)
            }
            .buttonStyle(VermilionButtonStyle())
        }
        .inkCard(padding: isTight ? 16 : 20)
    }
}

private enum CompactRouteState: Equatable {
    case complete
    case current
    case locked
}

private struct CompactRoutePreview: View {

    let masteries: [KanjiMastery]
    let currentLessonID: String
    let readableCount: Int

    private var studiedIDs: Set<String> {
        Set(masteries.filter { $0.totalAttempts > 0 }.map(\.kanjiID))
    }

    private var routeLessons: [KanjiLesson] {
        let catalog = KanjiCatalog.stationDistrict
        let currentIndex = catalog.firstIndex(where: { $0.id == currentLessonID }) ?? 0
        let start = min(max(0, currentIndex - 1), max(0, catalog.count - 4))
        return Array(catalog[start..<min(start + 4, catalog.count)])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    SectionEyebrow(text: "Route ahead")
                    Text(readableCount == 0 ? "The first sign is waiting." : "\(readableCount) signs now read clearly.")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ExpeditionTheme.textPrimary)
                }
                Spacer()
                Text("\(studiedIDs.count) / \(KanjiCatalog.stationDistrict.count)")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.textTertiary)
            }

            ZStack {
                Capsule()
                    .fill(ExpeditionTheme.indigoSoft.opacity(0.86))
                    .frame(height: 2)
                    .padding(.horizontal, 29)

                HStack(spacing: 3) {
                    ForEach(Array(routeLessons.enumerated()), id: \.element.id) { index, lesson in
                        MiniRouteStop(lesson: lesson, state: state(for: lesson.id), number: index + 1)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .inkCard(padding: 16)
    }

    private func state(for lessonID: String) -> CompactRouteState {
        if studiedIDs.contains(lessonID) { return .complete }
        if currentLessonID == lessonID { return .current }
        return .locked
    }
}

private struct MiniRouteStop: View {
    private enum StateName: String {
        case complete = "Complete"
        case current = "Current"
        case locked = "Locked"
    }

    let lesson: KanjiLesson
    let state: CompactRouteState
    let number: Int

    private var isComplete: Bool { state == .complete }
    private var isCurrent: Bool { state == .current }

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                Circle()
                    .fill(fill)
                    .frame(width: isCurrent ? 42 : 34, height: isCurrent ? 42 : 34)
                    .overlay { Circle().stroke(stroke, lineWidth: isCurrent ? 2 : 1) }
                Image(systemName: symbol)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(symbolColor)
            }
            Text(lesson.kanji)
                .font(.system(.headline, design: .serif, weight: .bold))
                .foregroundStyle(labelColor)
            Text("\(number)")
                .font(.caption2.monospacedDigit().weight(.bold))
                .foregroundStyle(ExpeditionTheme.textTertiary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(lesson.meaning), \(isComplete ? StateName.complete.rawValue : isCurrent ? StateName.current.rawValue : StateName.locked.rawValue)")
    }

    private var fill: Color {
        if isComplete { return ExpeditionTheme.indigo }
        if isCurrent { return ExpeditionTheme.raisedPaper }
        return ExpeditionTheme.insetPaper
    }

    private var stroke: Color {
        isCurrent ? ExpeditionTheme.vermilion : ExpeditionTheme.border
    }

    private var symbol: String {
        if isComplete { return "checkmark" }
        if isCurrent { return "figure.walk" }
        return "lock.fill"
    }

    private var symbolColor: Color {
        isComplete ? ExpeditionTheme.onIndigo : isCurrent ? ExpeditionTheme.vermilion : ExpeditionTheme.textTertiary
    }

    private var labelColor: Color {
        isCurrent ? ExpeditionTheme.vermilion : isComplete ? ExpeditionTheme.indigo : ExpeditionTheme.textTertiary
    }
}

#Preview {
    ExpeditionHomeView(player: PlayerProgress(), masteries: [])
        .environment(AppModel())
        .environment(AudioCoach())
        .background(PaperBackground())
}
