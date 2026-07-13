import SwiftUI

struct PassportView: View {
    let player: PlayerProgress
    let masteries: [KanjiMastery]
    @State private var page = 0

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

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

    private var pages: [[PassportEntry]] {
        stride(from: 0, to: entries.count, by: 4).map { start in
            Array(entries[start..<min(start + 4, entries.count)])
        }
    }

    private var visiblePage: Int {
        min(max(0, page), max(0, pages.count - 1))
    }

    private var visibleEntries: [PassportEntry] {
        guard !pages.isEmpty else { return [] }
        return pages[visiblePage]
    }

    private var readableCount: Int {
        masteries.filter { $0.totalAttempts > 0 && $0.average >= 0.25 }.count
    }

    private var dueCount: Int {
        masteries.filter { $0.totalAttempts > 0 && $0.nextReview <= .now }.count
    }

    var body: some View {
        GeometryReader { proxy in
            let isTight = proxy.size.height < 680

            VStack(alignment: .leading, spacing: isTight ? 12 : 16) {
                header
                HStack(spacing: 8) {
                    StatPill(symbol: "character.book.closed.fill", text: "\(readableCount) readable")
                    StatPill(symbol: "calendar", text: "\(dueCount) due")
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(visibleEntries) { entry in
                        PassportCard(entry: entry, mastery: entry.mastery)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                pageControls
            }
            .padding(.horizontal, 20)
            .padding(.top, isTight ? 10 : 18)
            .padding(.bottom, isTight ? 8 : 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .onChange(of: pages.count) { _, count in
            page = min(page, max(0, count - 1))
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionEyebrow(text: "Field journal")
            Text("Kanji passport")
                .font(.system(.title, design: .serif, weight: .bold))
                .foregroundStyle(ExpeditionTheme.textPrimary)
            Text("Each spread holds four field signs. Turn the page, never the whole screen.")
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.textSecondary)
        }
    }

    private var pageControls: some View {
        HStack(spacing: 12) {
            Button("Previous spread", systemImage: "chevron.left") {
                page = max(0, visiblePage - 1)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(FieldToolButtonStyle())
            .disabled(visiblePage == 0)

            Spacer()

            VStack(spacing: 1) {
                Text("SPREAD \(visiblePage + 1) OF \(max(1, pages.count))")
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .tracking(1)
                    .foregroundStyle(ExpeditionTheme.textTertiary)
                Text("\(visibleEntries.count) signs in view")
                    .font(.caption2)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
            }

            Spacer()

            Button("Next spread", systemImage: "chevron.right") {
                page = min(max(0, pages.count - 1), visiblePage + 1)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(FieldToolButtonStyle())
            .disabled(visiblePage >= pages.count - 1)
        }
        .accessibilityElement(children: .contain)
    }
}

private struct PassportCard: View {
    let entry: PassportEntry
    let mastery: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                JapaneseAudioButton(text: entry.kanji) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(entry.kanji)
                        JapaneseAudioIndicator(text: entry.kanji)
                            .font(.caption2)
                    }
                    .font(.system(size: 46, weight: .medium, design: .serif))
                    .foregroundStyle(entry.isUnlocked ? ExpeditionTheme.textPrimary : ExpeditionTheme.textTertiary)
                }
                Spacer(minLength: 4)
                MasterySeal(values: [mastery, mastery * 0.9, mastery * 0.78, mastery * 0.65], size: 38)
                    .opacity(entry.isUnlocked ? 1 : 0.55)
            }

            Text(entry.meaning)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(entry.isUnlocked ? ExpeditionTheme.textPrimary : ExpeditionTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if entry.isUnlocked {
                JapaneseInlineAudioText(text: entry.reading)
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Label("Route ahead", systemImage: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
            }

            Spacer(minLength: 2)
            ThinProgressBar(progress: entry.isUnlocked ? mastery : 0, tint: ExpeditionTheme.vermilion)
        }
        .inkCard(padding: 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    PassportView(player: PlayerProgress(), masteries: [])
        .environment(AudioCoach())
        .background(PaperBackground())
}
