import SwiftUI

struct AudioLessonView: View {
    @Environment(AudioCoach.self) private var audioCoach

    let lesson: KanjiLesson
    let onComplete: (Bool) -> Void

    @State private var selectedChoice: String?
    @State private var attempts = 0

    private var isCorrect: Bool { selectedChoice == lesson.audioReading }
    private var isPlaying: Bool { audioCoach.isPlaying(lesson.audioWord) }
    private var canContinue: Bool { isCorrect || attempts >= 2 }

    var body: some View {
        GeometryReader { proxy in
            let isTight = proxy.size.height < 590
            let hasFeedback = selectedChoice != nil
            let soundTileHeight: CGFloat = hasFeedback ? (isTight ? 112 : 128) : (isTight ? 126 : 150)
            let soundTileWidth = min(proxy.size.width - 112, isTight ? 176 : 202)

            VStack(spacing: hasFeedback ? (isTight ? 8 : 10) : (isTight ? 10 : 14)) {
                Spacer(minLength: hasFeedback ? 0 : (isTight ? 6 : 14))
                SectionEyebrow(text: "Sound before symbols")
                Text("What did you hear?")
                    .font(.system(.title, design: .serif, weight: .bold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)

                Button(action: playAudio) {
                    VStack(spacing: 9) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: isTight ? 30 : 34, weight: .semibold))
                        WaveformView(isActive: isPlaying)
                        Text("Tap to hear Japanese")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(ExpeditionTheme.indigo)
                    .frame(width: soundTileWidth, height: soundTileHeight)
                    .background(ExpeditionTheme.raisedPaper)
                    .overlay { RoundedRectangle(cornerRadius: 24).stroke(ExpeditionTheme.indigo.opacity(0.18), lineWidth: 1) }
                    .clipShape(.rect(cornerRadius: 24))
                }
                .buttonStyle(.plain)
                .accessibilityHint("Plays the word at a natural Japanese speaking rate")

                VStack(spacing: 8) {
                    ForEach(lesson.audioChoices, id: \.self) { choice in
                        answerButton(choice, compact: isTight)
                    }
                }

                feedbackSlot
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: isTight ? 40 : 48)
                    .layoutPriority(1)

                Button(canContinue ? (isCorrect ? "Continue to writing" : "Review and continue") : "Choose a reading to continue", systemImage: "arrow.right") {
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
        .onDisappear { audioCoach.stop() }
    }

    private func answerButton(_ choice: String, compact: Bool) -> some View {
        Button {
            audioCoach.play(choice)
            guard !isCorrect else { return }
            withAnimation(.smooth(duration: 0.24)) {
                selectedChoice = choice
                attempts += 1
            }
        } label: {
            HStack {
                Text(choice)
                    .font(.title3.weight(.semibold))
                Spacer()
                JapaneseAudioIndicator(text: choice)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.indigo)
                if selectedChoice == choice {
                    Image(systemName: choice == lesson.audioReading ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(choice == lesson.audioReading ? ExpeditionTheme.matcha : ExpeditionTheme.vermilion)
                }
            }
            .foregroundStyle(ExpeditionTheme.textPrimary)
            .padding(.horizontal, 15)
            .padding(.vertical, compact ? 10 : 13)
            .frame(minHeight: 48)
            .background(ExpeditionTheme.raisedPaper)
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selectedChoice == choice ? ExpeditionTheme.vermilion.opacity(0.7) : ExpeditionTheme.border, lineWidth: 1)
            }
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Plays this Japanese reading and selects it as the answer")
    }

    @ViewBuilder
    private var feedbackSlot: some View {
        if let selectedChoice {
            VStack(spacing: 3) {
                JapaneseInlineAudioText(text: selectedChoice == lesson.audioReading ? "That is \(lesson.audioReading)." : lesson.audioHint)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                JapaneseInlineAudioText(text: lesson.compoundNote)
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
            }
            .multilineTextAlignment(.center)
        } else {
            Text("Listen, then choose the reading that matches.")
                .font(.caption)
                .foregroundStyle(ExpeditionTheme.textTertiary)
                .multilineTextAlignment(.center)
        }
    }

    private func playAudio() {
        audioCoach.play(lesson.audioWord)
    }
}
