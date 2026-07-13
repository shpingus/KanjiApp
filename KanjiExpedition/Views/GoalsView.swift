import SwiftData
import SwiftUI

struct GoalsView: View {
    private enum PresentedSheet: Identifiable {
        case changeRoute
        case sources

        var id: String {
            switch self {
            case .changeRoute: "change-route"
            case .sources: "sources"
            }
        }
    }

    let player: PlayerProgress
    @State private var presentedSheet: PresentedSheet?

    private var goal: LearningGoal { player.learningGoal ?? .travel }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                currentRoute
                selectionRules
                sourcesCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .changeRoute:
                GoalPickerSheet(player: player)
            case .sources:
                SourcesLicensesSheet()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            SectionEyebrow(text: "Route settings")
            Text("Keep the route simple")
                .font(.system(.largeTitle, design: .serif, weight: .bold))
            Text("One focus shapes new material. Your due reviews never get pushed aside.")
                .foregroundStyle(ExpeditionTheme.inkSecondary)
        }
    }

    private var currentRoute: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: goal.symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(ExpeditionTheme.vermilion)
                    .clipShape(.rect(cornerRadius: 14))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    SectionEyebrow(text: "Your route")
                    Text(goal.title)
                        .font(.system(.title2, design: .serif, weight: .bold))
                    Text(goal.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.inkSecondary)
                }
                Spacer(minLength: 0)
            }

            Button("Change route", systemImage: "arrow.triangle.2.circlepath") {
                presentedSheet = .changeRoute
            }
            .buttonStyle(.bordered)
            .tint(ExpeditionTheme.indigo)
        }
        .inkCard()
    }

    private var selectionRules: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionEyebrow(text: "What arrives next")
            RouteRuleRow(number: 1, title: "Due review", detail: "What you are about to forget comes first.")
            RouteRuleRow(number: 2, title: goal.title, detail: "New kanji are chosen for your selected route.")
            RouteRuleRow(number: 3, title: "Weak skill", detail: "When the district is complete, the least stable skill gets practice.")
        }
        .inkCard()
    }

    private var sourcesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "books.vertical.fill")
                    .foregroundStyle(ExpeditionTheme.indigo)
                    .accessibilityHidden(true)
                Text("Japanese data sources")
                    .font(.headline)
            }
            Text("Kanji references, stroke-order data, and Japanese pronunciation files are bundled for offline learning. View the source and licence details.")
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.inkSecondary)
            Button("View sources and licences", systemImage: "doc.text") {
                presentedSheet = .sources
            }
            .buttonStyle(.bordered)
            .tint(ExpeditionTheme.indigo)
        }
        .inkCard()
    }
}

private struct RouteRuleRow: View {
    let number: Int
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number, format: .number)
                .font(.caption.monospacedDigit().weight(.bold))
                .foregroundStyle(ExpeditionTheme.vermilion)
                .frame(width: 25, height: 25)
                .background(ExpeditionTheme.vermilion.opacity(0.09))
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.inkSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct GoalPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var player: PlayerProgress

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Choose what should influence new material. Reviews stay first either way.")
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.inkSecondary)
                        .padding(.bottom, 4)

                    ForEach(LearningGoal.allCases) { goal in
                        Button {
                            select(goal)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: goal.symbol)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(player.learningGoal == goal ? .white : ExpeditionTheme.indigo)
                                    .frame(width: 42, height: 42)
                                    .background(player.learningGoal == goal ? ExpeditionTheme.vermilion : ExpeditionTheme.indigo.opacity(0.08))
                                    .clipShape(.rect(cornerRadius: 12))
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(goal.title).font(.headline)
                                    Text(goal.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(ExpeditionTheme.inkSecondary)
                                }
                                Spacer(minLength: 0)
                                if player.learningGoal == goal {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(ExpeditionTheme.vermilion)
                                        .accessibilityHidden(true)
                                }
                            }
                            .padding(14)
                            .background(ExpeditionTheme.raisedPaper)
                            .overlay { RoundedRectangle(cornerRadius: 16).stroke(ExpeditionTheme.border) }
                            .clipShape(.rect(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(goal.title)
                        .accessibilityHint(goal.subtitle)
                        .accessibilityAddTraits(player.learningGoal == goal ? .isSelected : [])
                    }
                }
                .padding(20)
            }
            .background(PaperBackground())
            .navigationTitle("Change route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func select(_ goal: LearningGoal) {
        player.setLearningGoal(goal)
        try? modelContext.save()
        dismiss()
    }
}

private struct SourcesLicensesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Kanji Expedition preloads \(OfflineKanjiLibrary.joyoKanjiCount.formatted()) Jōyō kanji records and \(OfflineKanjiLibrary.totalStrokeCount.formatted()) ordered drawing guides, so lessons work without a network connection.")
                } header: {
                    Text("Offline library")
                }

                Section {
                    SourceRow(
                        title: "KANJIDIC2 + JMdict",
                        detail: "Bundled kanji metadata, readings, and meanings. EDRDG, CC BY-SA 4.0. JMdict is reserved for the curated vocabulary layer.",
                        sourceURL: URL(string: "https://www.edrdg.org/wiki/index.php/KANJIDIC_Project")!,
                        licenceURL: URL(string: "https://www.edrdg.org/edrdg/licence.html")!
                    )
                    SourceRow(
                        title: "KanjiVG",
                        detail: "Bundled packed drawing guides derived from ordered stroke paths. Ulrich Apel and contributors, CC BY-SA 3.0.",
                        sourceURL: URL(string: "https://github.com/KanjiVG/kanjivg")!,
                        licenceURL: URL(string: "https://creativecommons.org/licenses/by-sa/3.0/")!
                    )
                    SourceRow(
                        title: "Kanji Alive",
                        detail: "Planned source for future curated examples and human-recorded audio; not bundled in this build. CC BY 4.0.",
                        sourceURL: URL(string: "https://kanjialive.com/")!,
                        licenceURL: URL(string: "https://creativecommons.org/licenses/by/4.0/")!
                    )
                } header: {
                    Text("Sources")
                } footer: {
                    Text("Source data is credited and versioned in the app repository. JLPT coverage is an estimate because the current exam publishes no official kanji list.")
                }
            }
            .navigationTitle("Sources & licences")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct SourceRow: View {
    let title: String
    let detail: String
    let sourceURL: URL
    let licenceURL: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.inkSecondary)
            HStack(spacing: 14) {
                Link("Source", destination: sourceURL)
                Link("Licence", destination: licenceURL)
            }
            .font(.caption.weight(.semibold))
            .tint(ExpeditionTheme.indigo)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    GoalsView(player: PlayerProgress(learningGoalID: LearningGoal.travel.rawValue))
        .background(PaperBackground())
}
