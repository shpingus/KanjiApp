import SwiftData
import SwiftUI

struct OnboardingFlowView: View {
    private enum Step: Hashable {
        case goal
        case writingExperience
    }

    @Environment(\.modelContext) private var modelContext
    @Bindable var player: PlayerProgress

    @State private var step: Step = .goal
    @State private var selectedGoal: LearningGoal?
    @State private var selectedWritingExperience: WritingExperience?

    var body: some View {
        ZStack {
            PaperBackground()
            GeometryReader { proxy in
                let isTight = proxy.size.height < 700

                VStack(alignment: .leading, spacing: isTight ? 14 : 20) {
                    Spacer(minLength: isTight ? 8 : 24)
                    page
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, isTight ? 16 : 28)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .sensoryFeedback(.selection, trigger: selectedGoal)
        .sensoryFeedback(.selection, trigger: selectedWritingExperience)
    }

    @ViewBuilder
    private var page: some View {
        switch step {
        case .goal:
            onboardingHeader
            goalChoices
        case .writingExperience:
            writingExperienceHeader
            writingExperienceChoices
            assessmentConfirmation
            Button("Back", systemImage: "chevron.left") {
                withAnimation(.smooth(duration: 0.24)) {
                    step = .goal
                    selectedWritingExperience = nil
                }
            }
            .buttonStyle(FieldToolButtonStyle())
            .disabled(selectedWritingExperience != nil)
        }
    }

    private var onboardingHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionEyebrow(text: "Step 1 of 2 · Open your field journal")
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
                    isSelected: selectedGoal == goal
                ) {
                    chooseGoal(goal)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Choose your learning route")
    }

    private var writingExperienceHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionEyebrow(text: "Step 2 of 2 · Set your first hint")
            Text("How comfortable are you writing kanji?")
                .font(.system(.title, design: .serif, weight: .bold))
                .foregroundStyle(ExpeditionTheme.textPrimary)
            Text("Pick the closest answer. Each kanji will quickly earn its own level from your writing.")
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.textSecondary)
        }
    }

    private var writingExperienceChoices: some View {
        VStack(spacing: 10) {
            ForEach(WritingExperience.allCases) { experience in
                WritingExperienceChoiceButton(
                    experience: experience,
                    isSelected: selectedWritingExperience == experience
                ) {
                    chooseWritingExperience(experience)
                }
                .disabled(selectedWritingExperience != nil)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Choose your writing experience")
    }

    @ViewBuilder
    private var assessmentConfirmation: some View {
        if let selectedWritingExperience {
            HStack(spacing: 9) {
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(ExpeditionTheme.matcha)
                    .accessibilityHidden(true)
                Text("Starting with \(selectedWritingExperience.initialPracticeMode.accessibilityDescription).")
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

    private func chooseGoal(_ goal: LearningGoal) {
        withAnimation(.smooth(duration: 0.24)) {
            selectedGoal = goal
            step = .writingExperience
        }
    }

    private func chooseWritingExperience(_ writingExperience: WritingExperience) {
        guard selectedWritingExperience == nil, let selectedGoal else { return }
        withAnimation(.smooth(duration: 0.24)) {
            selectedWritingExperience = writingExperience
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(480))
            guard !Task.isCancelled else { return }
            player.completeOnboarding(goal: selectedGoal, writingExperience: writingExperience)
            try? modelContext.save()
        }
    }
}

private struct GoalChoiceButton: View {
    let goal: LearningGoal
    let isSelected: Bool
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

private struct WritingExperienceChoiceButton: View {
    let experience: WritingExperience
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: experience.symbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.indigo)
                    .frame(width: 40, height: 40)
                    .background(isSelected ? ExpeditionTheme.vermilion.opacity(0.92) : ExpeditionTheme.indigo.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 12))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(experience.title)
                        .font(.headline)
                        .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.textPrimary)
                    Text(experience.subtitle)
                        .font(.caption)
                        .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "arrow.right.circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? ExpeditionTheme.onVermilion : ExpeditionTheme.textTertiary)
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
        .accessibilityLabel(experience.title)
        .accessibilityHint(experience.subtitle)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    OnboardingFlowView(player: PlayerProgress())
}
