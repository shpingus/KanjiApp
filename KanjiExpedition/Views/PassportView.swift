import SwiftUI

struct PassportView: View {
    let player: PlayerProgress
    let masteries: [KanjiMastery]
    private let columns = [GridItem(.adaptive(minimum: 148), spacing: 14)]

    private var selection: LessonSelection? {
        LessonSelector.select(
            lessons: KanjiCatalog.stationDistrict,
            masteries: masteries.map(\.snapshot),
            goal: player.learningGoal ?? .travel
        )
    }

    private var entries: [PassportEntry] {
        let studiedIDs = Set(masteries.filter { $0.totalAttempts > 0 }.map(\.kanjiID))
        return KanjiCatalog.stationDistrict.map { lesson in
            PassportEntry(
                id: lesson.id,
                kanji: lesson.kanji,
                meaning: lesson.meaning,
                reading: lesson.primaryReading,
                mastery: masteries.first(where: { $0.kanjiID == lesson.id })?.average ?? 0,
                isUnlocked: studiedIDs.contains(lesson.id) || selection?.lesson.id == lesson.id
            )
        }
    }

    private var readableCount: Int {
        masteries.filter { $0.totalAttempts > 0 && $0.average >= 0.25 }.count
    }

    private var dueCount: Int {
        masteries.filter { $0.totalAttempts > 0 && $0.nextReview <= .now }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 5) {
                    SectionEyebrow(text: "Field journal")
                    Text("Kanji passport")
                        .font(.system(.largeTitle, design: .serif, weight: .bold))
                    Text("Ink fills only when knowledge survives time and context.")
                        .foregroundStyle(ExpeditionTheme.inkSecondary)
                }

                HStack(spacing: 8) {
                    StatPill(symbol: "character.book.closed.fill", text: "\(readableCount) readable")
                    StatPill(symbol: "calendar", text: "\(dueCount) due")
                    StatPill(symbol: "internaldrive.fill", text: "\(OfflineKanjiLibrary.joyoKanjiCount.formatted()) offline")
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(entries) { entry in
                        PassportCard(entry: entry, mastery: entry.mastery)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

}

private struct PassportCard: View {
    let entry: PassportEntry
    let mastery: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                JapaneseAudioButton(text: entry.kanji) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(entry.kanji)
                        JapaneseAudioIndicator(text: entry.kanji)
                            .font(.caption2)
                    }
                    .font(.system(size: 54, weight: .medium, design: .serif))
                    .foregroundStyle(entry.isUnlocked ? ExpeditionTheme.ink : ExpeditionTheme.inkMuted.opacity(0.45))
                }
                Spacer()
                MasterySeal(values: [mastery, mastery * 0.9, mastery * 0.78, mastery * 0.65], size: 44)
                    .opacity(entry.isUnlocked ? 1 : 0.25)
            }
            Text(entry.meaning)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(entry.isUnlocked ? ExpeditionTheme.ink : ExpeditionTheme.inkMuted)
            if entry.isUnlocked {
                JapaneseInlineAudioText(text: entry.reading)
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.inkTertiary)
                    .lineLimit(2)
            } else {
                Text("Complete the route to reveal")
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.inkTertiary)
                    .lineLimit(2)
            }
            ThinProgressBar(progress: entry.isUnlocked ? mastery : 0, tint: ExpeditionTheme.vermilion)
        }
        .inkCard()
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    PassportView(player: PlayerProgress(), masteries: [])
        .environment(AudioCoach())
        .background(PaperBackground())
}
