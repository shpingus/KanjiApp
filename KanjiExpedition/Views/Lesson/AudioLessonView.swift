import SwiftUI

struct AudioLessonView: View {
    let lesson: KanjiLesson
    let onComplete: (Bool) -> Void

    @State private var audioCoach = AudioCoach()
    @State private var selectedChoice: String?
    @State private var isPlaying = false
    @State private var attempts = 0

    private var isCorrect: Bool { selectedChoice == lesson.audioReading }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 18)
                SectionEyebrow(text: "Sound before symbols")
                Text("What did you hear?")
                    .font(.system(.largeTitle, design: .serif, weight: .bold))

                Button(action: playAudio) {
                    VStack(spacing: 12) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 36, weight: .semibold))
                        WaveformView(isActive: isPlaying)
                        Text("Tap to hear Japanese")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(ExpeditionTheme.indigo)
                    .frame(width: 210, height: 180)
                    .background(ExpeditionTheme.raisedPaper)
                    .overlay { RoundedRectangle(cornerRadius: 28).stroke(ExpeditionTheme.indigo.opacity(0.18), lineWidth: 1) }
                    .clipShape(.rect(cornerRadius: 28))
                }
                .buttonStyle(.plain)
                .accessibilityHint("Plays the word at a natural Japanese speaking rate")

                VStack(spacing: 10) {
                    ForEach(lesson.audioChoices, id: \.self) { choice in
                        answerButton(choice)
                    }
                }
                .padding(.horizontal, 20)

                if let selectedChoice {
                    feedback(selectedChoice)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if isCorrect || attempts >= 2 {
                    Button(isCorrect ? "Continue to writing" : "Review and continue", systemImage: "arrow.right") {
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
        .onDisappear { audioCoach.stop() }
    }

    private func answerButton(_ choice: String) -> some View {
        Button {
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
                if selectedChoice == choice {
                    Image(systemName: choice == lesson.audioReading ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(choice == lesson.audioReading ? ExpeditionTheme.matcha : ExpeditionTheme.vermilion)
                }
            }
            .foregroundStyle(ExpeditionTheme.ink)
            .padding(17)
            .background(ExpeditionTheme.raisedPaper)
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selectedChoice == choice ? ExpeditionTheme.vermilion.opacity(0.7) : ExpeditionTheme.border, lineWidth: 1)
            }
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func feedback(_ choice: String) -> some View {
        VStack(spacing: 7) {
            Text(choice == lesson.audioReading ? "That is \(lesson.audioReading)." : lesson.audioHint)
                .font(.headline)
            Text(lesson.compoundNote)
                .font(.subheadline)
                .foregroundStyle(ExpeditionTheme.inkSecondary)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
    }

    private func playAudio() {
        audioCoach.speak(lesson.audioWord)
        withAnimation(.smooth(duration: 0.2)) { isPlaying = true }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.smooth(duration: 0.2)) { isPlaying = false }
        }
    }
}
