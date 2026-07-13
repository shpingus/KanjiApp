import SwiftData
import SwiftUI

struct OnboardingFlowView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var player: PlayerProgress

    @State private var selectedGoal: LearningGoal?

    var body: some View {
        ZStack {
            PaperBackground()
            GeometryReader { proxy in
                let isTight = proxy.size.height < 700

                VStack(alignment: .leading, spacing: isTight ? 14 : 20) {
                    Spacer(minLength: isTight ? 8 : 24)
                    onboardingHeader
                    goalChoices
                    selectionConfirmation
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, isTight ? 16 : 28)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .sensoryFeedback(.selection, trigger: selectedGoal)
    }

    private var onboardingHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionEyebrow(text: "Open your field journal")
            Text("Why are you learning kanji?")
                .font(.system(.title, design: .serif, weight: .bold))
                .foregroundStyle(ExpeditionTheme.textPrimary)
            Text("Choose the destination that matters now. Reviews still arrive first, and you can change the route later.")
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.textSecondary)
        }
    }

    private var goalChoices: some View {
        VStack(spacing: 10) {
            ForEach(LearningGoal.allCases) { goal in
                GoalChoiceButton(
                    goal: goal,
                    isSelected: selectedGoal == goal,
                    isDimmed: selectedGoal != nil && selectedGoal != goal
                ) {
                    choose(goal)
                }
                .disabled(selectedGoal != nil)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Choose your learning route")
    }

    @ViewBuilder
    private var selectionConfirmation: some View {
        if let selectedGoal {
            HStack(spacing: 9) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(ExpeditionTheme.matcha)
                    .accessibilityHidden(true)
                Text("Your \(selectedGoal.routeLabel.lowercased()) is set.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                Spacer()
                ProgressView()
                    .tint(ExpeditionTheme.vermilion)
            }
            .padding(.horizontal, 4)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    private func choose(_ goal: LearningGoal) {
        guard selectedGoal == nil else { return }
        withAnimation(.smooth(duration: 0.24)) {
            selectedGoal = goal
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(620))
            guard !Task.isCancelled else { return }
            player.setLearningGoal(goal)
            try? modelContext.save()
        }
    }
}

private struct GoalChoiceButton: View {
    let goal: LearningGoal
    let isSelected: Bool
    let isDimmed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: goal.symbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.indigo)
                    .frame(width: 40, height: 40)
                    .background(isSelected ? ExpeditionTheme.vermilion.opacity(0.92) : ExpeditionTheme.indigo.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 12))
                    .opacity(isDimmed ? 0.56 : 1)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(goal.title)
                        .font(.headline)
                        .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.textPrimary)
                    Text(goal.subtitle)
                        .font(.caption)
                        .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "arrow.right.circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.textTertiary)
                    .opacity(isDimmed ? 0.56 : 1)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(isSelected ? ExpeditionTheme.vermilion : ExpeditionTheme.raisedPaper)
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? ExpeditionTheme.vermilion : ExpeditionTheme.border, lineWidth: 1)
            }
            .clipShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(goal.title)
        .accessibilityHint(goal.subtitle)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    OnboardingFlowView(player: PlayerProgress())
}
