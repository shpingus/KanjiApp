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
        GeometryReader { proxy in
            let isTight = proxy.size.height < 680

            VStack(alignment: .leading, spacing: isTight ? 12 : 16) {
                header
                currentRoute
                selectionRules
                Spacer(minLength: 0)
                sourcesButton
            }
            .padding(.horizontal, 20)
            .padding(.top, isTight ? 10 : 18)
            .padding(.bottom, isTight ? 8 : 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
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
        VStack(alignment: .leading, spacing: 4) {
            SectionEyebrow(text: "Route settings")
            Text("Keep the route simple")
                .font(.system(.title, design: .serif, weight: .bold))
                .foregroundStyle(ExpeditionTheme.textPrimary)
            Text("One focus shapes new material. Your due reviews never get pushed aside.")
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.textSecondary)
        }
    }

    private var currentRoute: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: goal.symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.onVermilion)
                    .frame(width: 46, height: 46)
                    .background(ExpeditionTheme.vermilion)
                    .clipShape(.rect(cornerRadius: 14))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    SectionEyebrow(text: "Your route")
                    Text(goal.title)
                        .font(.system(.title3, design: .serif, weight: .bold))
                        .foregroundStyle(ExpeditionTheme.textPrimary)
                    Text(goal.subtitle)
                        .font(.caption)
                        .foregroundStyle(ExpeditionTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Button("Change route", systemImage: "arrow.triangle.2.circlepath") {
                presentedSheet = .changeRoute
            }
            .buttonStyle(FieldToolButtonStyle())
        }
        .inkCard(padding: 16)
    }

    private var selectionRules: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: "What arrives next")
            RouteRuleRow(number: 1, title: "Due review", detail: "What you are about to forget comes first.")
            RouteRuleRow(number: 2, title: goal.title, detail: "New kanji follow your selected route.")
            RouteRuleRow(number: 3, title: "Weak skill", detail: "The least stable skill gets practice.")
        }
        .inkCard(padding: 16)
    }

    private var sourcesButton: some View {
        Button("Offline sources & licences", systemImage: "books.vertical.fill") {
            presentedSheet = .sources
        }
        .buttonStyle(FieldToolButtonStyle())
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
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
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
            VStack(alignment: .leading, spacing: 12) {
                Text("Choose what should influence new material. Reviews stay first either way.")
                    .font(.subheadline)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
                    .padding(.bottom, 4)

                ForEach(LearningGoal.allCases) { goal in
                    Button {
                        select(goal)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: goal.symbol)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(player.learningGoal == goal ? ExpeditionTheme.onVermilion : ExpeditionTheme.indigo)
                                .frame(width: 40, height: 40)
                                .background(player.learningGoal == goal ? ExpeditionTheme.vermilion : ExpeditionTheme.indigo.opacity(0.08))
                                .clipShape(.rect(cornerRadius: 12))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(goal.title)
                                    .font(.headline)
                                    .foregroundStyle(ExpeditionTheme.textPrimary)
                                Text(goal.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(ExpeditionTheme.textSecondary)
                            }
                            Spacer(minLength: 0)
                            if player.learningGoal == goal {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(ExpeditionTheme.vermilion)
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(12)
                        .background(ExpeditionTheme.raisedPaper)
                        .overlay { RoundedRectangle(cornerRadius: 16).stroke(ExpeditionTheme.border) }
                        .clipShape(.rect(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(goal.title)
                    .accessibilityHint(goal.subtitle)
                    .accessibilityAddTraits(player.learningGoal == goal ? .isSelected : [])
                }

                Spacer(minLength: 0)
            }
            .padding(20)
            .background(PaperBackground())
            .navigationTitle("Change route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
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
            VStack(alignment: .leading, spacing: 12) {
                SectionEyebrow(text: "Offline library")
                Text("The journal ships \(OfflineKanjiLibrary.joyoKanjiCount.formatted()) Jōyō records and \(OfflineKanjiLibrary.totalStrokeCount.formatted()) stroke guides, so each route works without a network connection.")
                    .font(.subheadline)
                    .foregroundStyle(ExpeditionTheme.textSecondary)

                SourceRow(
                    title: "KANJIDIC2 + JMdict",
                    detail: "Kanji metadata and readings. EDRDG, CC BY-SA 4.0.",
                    sourceURL: URL(string: "https://www.edrdg.org/wiki/index.php/KANJIDIC_Project")!,
                    licenceURL: URL(string: "https://www.edrdg.org/edrdg/licence.html")!
                )
                SourceRow(
                    title: "KanjiVG",
                    detail: "Ordered drawing guides. Ulrich Apel and contributors, CC BY-SA 3.0.",
                    sourceURL: URL(string: "https://github.com/KanjiVG/kanjivg")!,
                    licenceURL: URL(string: "https://creativecommons.org/licenses/by-sa/3.0/")!
                )
                SourceRow(
                    title: "Kanji Alive",
                    detail: "Future curated examples and human-recorded audio, CC BY 4.0.",
                    sourceURL: URL(string: "https://kanjialive.com/")!,
                    licenceURL: URL(string: "https://creativecommons.org/licenses/by/4.0/")!
                )

                Spacer(minLength: 0)
            }
            .padding(20)
            .background(PaperBackground())
            .navigationTitle("Sources & licences")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}

private struct SourceRow: View {
    let title: String
    let detail: String
    let sourceURL: URL
    let licenceURL: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
                .foregroundStyle(ExpeditionTheme.textPrimary)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.textSecondary)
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
