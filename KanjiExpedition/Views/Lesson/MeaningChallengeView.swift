import SwiftUI

struct MeaningChallengeView: View {
    let lesson: KanjiLesson
    let onComplete: (Bool) -> Void

    @State private var selectedChoice: String?
    @State private var attempts = 0

    private var isCorrect: Bool { selectedChoice == lesson.meaning }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 16)
                SectionEyebrow(text: "Platform challenge")
                Text("Read it in the world")
                    .font(.system(.largeTitle, design: .serif, weight: .bold))

                VStack(spacing: 10) {
                    JapaneseAudioButton(text: lesson.context) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(lesson.context)
                            JapaneseAudioIndicator(text: lesson.context)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(ExpeditionTheme.vermilion)
                        }
                        .font(.system(size: 46, weight: .semibold, design: .serif))
                        .foregroundStyle(ExpeditionTheme.ink)
                    }
                    Text(lesson.contextTranslation)
                        .font(.subheadline)
                        .foregroundStyle(ExpeditionTheme.inkTertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .inkCard()
                .padding(.horizontal, 20)

                JapaneseInlineAudioText(text: lesson.meaningQuestion)
                    .font(.headline)
                    .multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    ForEach(lesson.meaningChoices, id: \.self) { choice in
                        Button {
                            guard !isCorrect else { return }
                            withAnimation(.smooth(duration: 0.24)) {
                                selectedChoice = choice
                                attempts += 1
                            }
                        } label: {
                            HStack {
                                Text(choice).font(.headline)
                                Spacer()
                                if selectedChoice == choice {
                                    Image(systemName: choice == lesson.meaning ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundStyle(choice == lesson.meaning ? ExpeditionTheme.matcha : ExpeditionTheme.vermilion)
                                }
                            }
                            .foregroundStyle(ExpeditionTheme.ink)
                            .padding(17)
                            .background(ExpeditionTheme.raisedPaper)
                            .overlay { RoundedRectangle(cornerRadius: 14).stroke(selectedChoice == choice ? ExpeditionTheme.vermilion.opacity(0.7) : ExpeditionTheme.border) }
                            .clipShape(.rect(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)

                if let selectedChoice {
                    VStack(spacing: 5) {
                        JapaneseInlineAudioText(text: selectedChoice == lesson.meaning ? "You read through the sign." : lesson.correctionExplanation)
                            .font(.headline)
                        JapaneseInlineAudioText(text: lesson.successExplanation)
                            .font(.subheadline)
                            .foregroundStyle(ExpeditionTheme.inkSecondary)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                }

                if isCorrect || attempts >= 2 {
                    Button(isCorrect ? "Finish the route" : "Review and finish", systemImage: "seal.fill") {
                        onComplete(isCorrect)
                    }
                    .buttonStyle(VermilionButtonStyle())
                    .padding(.horizontal, 20)
                }
                Spacer(minLength: 24)
            }
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(isCorrect ? .success : .error, trigger: selectedChoice)
    }
}
