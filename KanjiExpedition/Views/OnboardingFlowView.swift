import SwiftData
import SwiftUI

struct OnboardingFlowView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var player: PlayerProgress

    @State private var selectedGoal: LearningGoal?

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    onboardingHeader
                    routeExplanation
                    goalChoices
                    selectionConfirmation
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .sensoryFeedback(.selection, trigger: selectedGoal)
    }

    private var onboardingHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: "Open your field journal")
            Text("Why are you learning kanji?")
                .font(.system(.largeTitle, design: .serif, weight: .bold))
                .foregroundStyle(ExpeditionTheme.ink)
            Text("Pick the destination that matters most today. It only decides what arrives first; you can change it later.")
                .font(.body)
                .foregroundStyle(ExpeditionTheme.inkSecondary)
        }
    }

    private var routeExplanation: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "map.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(ExpeditionTheme.vermilion)
                .frame(width: 42, height: 42)
                .background(ExpeditionTheme.vermilion.opacity(0.08))
                .clipShape(.rect(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("One route. No setup maze.")
                    .font(.headline)
                Text("Reviews always come first. New signs then follow your reason for learning.")
                    .font(.subheadline)
                    .foregroundStyle(ExpeditionTheme.inkSecondary)
            }
        }
        .inkCard()
        .accessibilityElement(children: .combine)
    }

    private var goalChoices: some View {
        VStack(spacing: 12) {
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
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(ExpeditionTheme.matcha)
                    .accessibilityHidden(true)
                Text("Your \(selectedGoal.routeLabel.lowercased()) is set.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.ink)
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
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: goal.symbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isSelected ? .white : ExpeditionTheme.indigo)
                    .frame(width: 44, height: 44)
                    .background(isSelected ? ExpeditionTheme.vermilion : ExpeditionTheme.indigo.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(goal.title)
                        .font(.headline)
                    Text(goal.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(isSelected ? ExpeditionTheme.raisedPaper.opacity(0.88) : ExpeditionTheme.inkSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "arrow.right.circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .white : ExpeditionTheme.inkTertiary)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(isSelected ? .white : ExpeditionTheme.ink)
            .padding(16)
            .background(isSelected ? ExpeditionTheme.vermilion : ExpeditionTheme.raisedPaper)
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isSelected ? ExpeditionTheme.vermilion : ExpeditionTheme.border, lineWidth: 1)
            }
            .clipShape(.rect(cornerRadius: 20))
            .opacity(isDimmed ? 0.48 : 1)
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
