import SwiftUI

struct MeaningChallengeView: View {
    let lesson: KanjiLesson
    let onComplete: (Bool) -> Void

    @State private var selectedChoice: String?
    @State private var attempts = 0

    private var isCorrect: Bool { selectedChoice == lesson.meaning }
    private var canContinue: Bool { isCorrect || attempts >= 2 }

    var body: some View {
        GeometryReader { proxy in
            let isTight = proxy.size.height < 590
            let hasFeedback = selectedChoice != nil

            VStack(spacing: hasFeedback ? (isTight ? 8 : 10) : (isTight ? 10 : 14)) {
                Spacer(minLength: hasFeedback ? 0 : (isTight ? 6 : 14))
                SectionEyebrow(text: "Platform challenge")
                Text("Read it in the world")
                    .font(.system(.title, design: .serif, weight: .bold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)

                contextCard(compact: isTight || hasFeedback)

                JapaneseInlineAudioText(text: lesson.meaningQuestion)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                    .multilineTextAlignment(.center)

                VStack(spacing: 8) {
                    ForEach(lesson.meaningChoices, id: \.self) { choice in
                        answerButton(choice, compact: isTight)
                    }
                }

                feedbackSlot
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: isTight ? 42 : 50)
                    .layoutPriority(1)

                Button(canContinue ? (isCorrect ? "Finish the route" : "Review and finish") : "Choose a meaning to continue", systemImage: "seal.fill") {
                    onComplete(isCorrect)
                }
                .buttonStyle(VermilionButtonStyle())
                .disabled(!canContinue)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, isTight ? 10 : 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sensoryFeedback(isCorrect ? .success : .error, trigger: selectedChoice)
    }

    private func contextCard(compact: Bool) -> some View {
        VStack(spacing: 6) {
            JapaneseAudioButton(text: lesson.context) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(lesson.context)
                    JapaneseAudioIndicator(text: lesson.context)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(ExpeditionTheme.vermilion)
                }
                .font(.system(size: compact ? 38 : 44, weight: .semibold, design: .serif))
                .foregroundStyle(ExpeditionTheme.textPrimary)
                .minimumScaleFactor(0.75)
            }
            Text(lesson.contextTranslation)
                .font(.caption)
                .foregroundStyle(ExpeditionTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 14 : 18)
        .inkCard(padding: 14)
    }

    private func answerButton(_ choice: String, compact: Bool) -> some View {
        Button {
            guard !isCorrect else { return }
            withAnimation(.smooth(duration: 0.24)) {
                selectedChoice = choice
                attempts += 1
            }
        } label: {
            HStack {
                Text(choice)
                    .font(.headline)
                Spacer()
                if selectedChoice == choice {
                    Image(systemName: choice == lesson.meaning ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(choice == lesson.meaning ? ExpeditionTheme.matcha : ExpeditionTheme.vermilion)
                }
            }
            .foregroundStyle(ExpeditionTheme.textPrimary)
            .padding(.horizontal, 15)
            .padding(.vertical, compact ? 10 : 13)
            .frame(minHeight: 48)
            .background(ExpeditionTheme.raisedPaper)
            .overlay { RoundedRectangle(cornerRadius: 14).stroke(selectedChoice == choice ? ExpeditionTheme.vermilion.opacity(0.7) : ExpeditionTheme.border) }
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var feedbackSlot: some View {
        if let selectedChoice {
            VStack(spacing: 3) {
                JapaneseInlineAudioText(text: selectedChoice == lesson.meaning ? "You read through the sign." : lesson.correctionExplanation)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                JapaneseInlineAudioText(text: lesson.successExplanation)
                    .font(.caption2)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
            }
            .multilineTextAlignment(.center)
        } else {
            Text("Use the sign and context to choose its meaning.")
                .font(.caption)
                .foregroundStyle(ExpeditionTheme.textTertiary)
                .multilineTextAlignment(.center)
        }
    }
}
