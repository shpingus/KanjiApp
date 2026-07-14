import SwiftData
import SwiftUI

struct LessonFlowView: View {
    private enum Step: Int, CaseIterable {
        case briefing
        case audio
        case writing
        case meaning
        case complete

        var progress: Double { Double(rawValue) / Double(Self.allCases.count - 1) }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let player: PlayerProgress
    let lesson: KanjiLesson
    let priorWritingMastery: Double?
    let priorWritingRecoveryTier: Int
    let initialWritingExperience: WritingExperience

    @State private var step: Step = .briefing
    @State private var showExitConfirmation = false
    @State private var audioCorrect = false
    @State private var writingResult: WritingPracticeResult?
    @State private var reward: LessonReward?

    init(
        player: PlayerProgress,
        lesson: KanjiLesson,
        priorWritingMastery: Double? = nil,
        priorWritingRecoveryTier: Int = 0,
        initialWritingExperience: WritingExperience = .newToKanji
    ) {
        self.player = player
        self.lesson = lesson
        self.priorWritingRecoveryTier = min(1, max(0, priorWritingRecoveryTier))
        self.initialWritingExperience = initialWritingExperience
        #if DEBUG
        let masteryArgument = ProcessInfo.processInfo.arguments
            .first(where: { $0.hasPrefix("--writing-mastery=") })?
            .replacingOccurrences(of: "--writing-mastery=", with: "")
        self.priorWritingMastery = masteryArgument.flatMap(Double.init) ?? priorWritingMastery
        #else
        self.priorWritingMastery = priorWritingMastery
        #endif
        #if DEBUG
        let stepArgument = ProcessInfo.processInfo.arguments.first(where: { $0.hasPrefix("--lesson-step=") })
        let rawStep = stepArgument.flatMap { Int($0.replacingOccurrences(of: "--lesson-step=", with: "")) }
        _step = State(initialValue: rawStep.flatMap(Step.init(rawValue:)) ?? .briefing)
        #endif
    }

    var body: some View {
        ZStack {
            PaperBackground()
            VStack(spacing: 0) {
                QuestHeader(
                    progress: step.progress,
                    title: lesson.district,
                    stepLabel: "Step \(step.rawValue + 1) of \(Step.allCases.count)",
                    closeAction: handleClose
                )
                content
                    .id(step)
                    .transition(reduceMotion ? .opacity : .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .confirmationDialog("Leave this expedition?", isPresented: $showExitConfirmation) {
            Button("Leave expedition", role: .destructive) { dismiss() }
            Button("Keep learning", role: .cancel) { }
        } message: {
            Text("Your current encounter has not been stamped yet.")
        }
        // Start this while the learner reads and listens, so entering writing
        // does not block on the 2.8 MB stroke library.
        .task(id: lesson.id, priority: .userInitiated) {
            await BundledLearningResources.shared.preloadStrokeLibrary()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .briefing:
            LessonBriefingView(lesson: lesson) { advance(to: .audio) }
        case .audio:
            AudioLessonView(lesson: lesson) { correct in
                audioCorrect = correct
                advance(to: .writing)
            }
        case .writing:
            GuidedDrawingView(
                lesson: lesson,
                priorWritingMastery: priorWritingMastery,
                priorWritingRecoveryTier: priorWritingRecoveryTier,
                initialWritingExperience: initialWritingExperience
            ) { result in
                writingResult = result
                advance(to: .meaning)
            }
        case .meaning:
            MeaningChallengeView(lesson: lesson) { correct in
                completeLesson(meaningCorrect: correct)
            }
        case .complete:
            CompletionView(lesson: lesson, reward: reward ?? .preview) { dismiss() }
        }
    }

    private func advance(to newStep: Step) {
        withAnimation(.smooth(duration: reduceMotion ? 0.01 : 0.34)) {
            step = newStep
        }
    }

    private func handleClose() {
        if step == .briefing || reward != nil {
            dismiss()
        } else {
            showExitConfirmation = true
        }
    }

    private func completeLesson(meaningCorrect: Bool) {
        guard reward == nil, let writingResult else { return }
        let earned = ProgressionEngine.reward(
            audioCorrect: audioCorrect,
            drawingScore: writingResult.score,
            meaningCorrect: meaningCorrect,
            usedGuide: writingResult.usedGuide
        )
        let allMasteries = (try? modelContext.fetch(FetchDescriptor<KanjiMastery>())) ?? []
        let mastery: KanjiMastery
        let isNew: Bool
        if let existing = allMasteries.first(where: { $0.kanjiID == lesson.id }) {
            mastery = existing
            isNew = false
        } else {
            mastery = KanjiMastery(kanjiID: lesson.id)
            modelContext.insert(mastery)
            isNew = true
        }

        mastery.audio = ProgressionEngine.advancedMastery(current: mastery.audio, performance: audioCorrect ? 1 : 0.55)
        mastery.writing = ProgressionEngine.advancedWritingMastery(
            current: mastery.writing,
            result: writingResult
        )
        mastery.writingRecoveryTier = ProgressionEngine.nextWritingRecoveryTier(
            previousTier: mastery.boundedWritingRecoveryTier,
            result: writingResult
        )
        mastery.recognition = ProgressionEngine.advancedMastery(current: mastery.recognition, performance: meaningCorrect ? 1 : 0.55)
        mastery.context = ProgressionEngine.advancedMastery(current: mastery.context, performance: (audioCorrect && meaningCorrect) ? 1 : 0.65)
        mastery.totalAttempts += 3
        mastery.nextReview = ProgressionEngine.nextReviewDate(
            from: .now,
            intervalDays: earned.reviewIntervalDays
        )

        modelContext.insert(PracticeAttempt(kanjiID: lesson.id, kind: "audio", score: audioCorrect ? 1 : 0.55, usedGuide: false))
        modelContext.insert(PracticeAttempt(kanjiID: lesson.id, kind: "writing", score: writingResult.score, usedGuide: writingResult.usedGuide))
        modelContext.insert(PracticeAttempt(kanjiID: lesson.id, kind: "context", score: meaningCorrect ? 1 : 0.55, usedGuide: false))

        player.xp += earned.xp
        player.completedLessons += 1
        player.learnedKanji += isNew ? 1 : 0
        player.districtProgress = min(1, player.districtProgress + earned.masteryGain * 0.35)
        if player.lastStudyDate.map({ !Calendar.current.isDateInToday($0) }) ?? true {
            player.streak += 1
        }
        player.lastStudyDate = .now
        try? modelContext.save()

        withAnimation(.smooth(duration: reduceMotion ? 0.01 : 0.42)) {
            reward = earned
            step = .complete
        }
    }
}

private struct QuestHeader: View {
    let progress: Double
    let title: String
    let stepLabel: String
    let closeAction: () -> Void

    var body: some View {
        VStack(spacing: 11) {
            HStack {
                Button("Close", systemImage: "xmark", action: closeAction)
                    .labelStyle(.iconOnly)
                    .font(.headline)
                    .foregroundStyle(ExpeditionTheme.inkSecondary)
                    .frame(width: 44, height: 44)
                VStack(spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(ExpeditionTheme.textPrimary)
                    Text(stepLabel)
                        .font(.caption2)
                        .foregroundStyle(ExpeditionTheme.textTertiary)
                }
                .frame(maxWidth: .infinity)
                StatPill(symbol: "lightbulb.fill", text: "3 clues")
            }
            ThinProgressBar(progress: progress)
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(ExpeditionTheme.raisedPaper)
        .overlay(alignment: .bottom) { Rectangle().fill(ExpeditionTheme.softBorder).frame(height: 1) }
    }
}

private struct LessonBriefingView: View {
    let lesson: KanjiLesson
    let onContinue: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let isTight = proxy.size.height < 590
            let glyphSize = min(
                proxy.size.width - 104,
                max(isTight ? 148 : 164, min(isTight ? 184 : 210, proxy.size.height * 0.34))
            )

            VStack(spacing: isTight ? 12 : 17) {
                Spacer(minLength: isTight ? 6 : 16)
                SectionEyebrow(text: "New field sign")

                JapaneseAudioButton(text: lesson.kanji) {
                    Text(lesson.kanji)
                        .font(.system(size: glyphSize * 0.64, weight: .medium, design: .serif))
                        .foregroundStyle(ExpeditionTheme.textPrimary)
                        .frame(width: glyphSize, height: glyphSize)
                        .background(ExpeditionTheme.insetPaper.opacity(0.55))
                        .overlay { RoundedRectangle(cornerRadius: 24).stroke(ExpeditionTheme.border) }
                        .overlay(alignment: .topTrailing) {
                            JapaneseAudioIndicator(text: lesson.kanji)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ExpeditionTheme.vermilion)
                                .frame(width: 38, height: 38)
                                .background(ExpeditionTheme.raisedPaper)
                                .overlay { Circle().stroke(ExpeditionTheme.border) }
                                .clipShape(Circle())
                                .padding(9)
                        }
                        .compositingGroup()
                        .clipShape(.rect(cornerRadius: 24))
                }

                VStack(spacing: 6) {
                    Text(lesson.meaning)
                        .font(.system(.title2, design: .serif, weight: .bold))
                        .foregroundStyle(ExpeditionTheme.textPrimary)
                    JapaneseInlineAudioText(text: lesson.primaryReading)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(ExpeditionTheme.vermilion)
                    JapaneseInlineAudioText(text: lesson.missionPrompt)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(ExpeditionTheme.textSecondary)
                }
                .padding(.horizontal, 18)

                HStack(spacing: 8) {
                    StatPill(symbol: "speaker.wave.2.fill", text: "Hear")
                    StatPill(symbol: "pencil.and.scribble", text: "Write")
                    StatPill(symbol: "signpost.right.fill", text: "Use")
                }

                Button("Start with sound", systemImage: "speaker.wave.2.fill", action: onContinue)
                    .buttonStyle(VermilionButtonStyle())
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, isTight ? 10 : 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct CompletionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    let lesson: KanjiLesson
    let reward: LessonReward
    let action: () -> Void

    @State private var hasContinued = false

    var body: some View {
        GeometryReader { proxy in
            let isTight = proxy.size.height < 590

            VStack(spacing: isTight ? 12 : 18) {
                Spacer(minLength: isTight ? 8 : 18)
                StampView(kanji: lesson.kanji, size: isTight ? 96 : 112)
                    .transition(.scale(scale: 1.35).combined(with: .opacity))
                SectionEyebrow(text: "Expedition stamped")
                Text("The sign is yours now.")
                    .font(.system(.title, design: .serif, weight: .bold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                    .multilineTextAlignment(.center)
                JapaneseInlineAudioText(text: "Stamped automatically. \(lesson.kanji) returns in a different context in \(reward.reviewIntervalDays) \(reward.reviewIntervalDays == 1 ? "day" : "days").")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
                    .padding(.horizontal, 12)

                HStack(spacing: 8) {
                    rewardStat(value: "+\(reward.xp)", label: "XP", compact: isTight)
                    rewardStat(value: "+1", label: "Readable", compact: isTight)
                    rewardStat(value: "\(reward.reviewIntervalDays)d", label: "Review", compact: isTight)
                }

                Spacer(minLength: 0)

                Button("Continue now", systemImage: "arrow.right", action: continueToDistrict)
                    .buttonStyle(VermilionButtonStyle())
                if !reduceMotion && !voiceOverEnabled {
                    Text("Returning to the district…")
                        .font(.caption2)
                        .foregroundStyle(ExpeditionTheme.textTertiary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, isTight ? 10 : 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sensoryFeedback(.success, trigger: reward.xp)
        .task(id: reward.xp) {
            guard !reduceMotion, !voiceOverEnabled else { return }
            try? await Task.sleep(for: .seconds(2.6))
            guard !Task.isCancelled else { return }
            continueToDistrict()
        }
    }

    private func continueToDistrict() {
        guard !hasContinued else { return }
        hasContinued = true
        action()
    }

    private func rewardStat(value: String, label: String, compact: Bool) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.title3.monospacedDigit().weight(.bold))
                .foregroundStyle(ExpeditionTheme.vermilion)
            Text(label)
                .font(.caption2)
                .foregroundStyle(ExpeditionTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 10 : 14)
        .background(ExpeditionTheme.raisedPaper)
        .overlay { RoundedRectangle(cornerRadius: 14).stroke(ExpeditionTheme.border) }
        .clipShape(.rect(cornerRadius: 14))
    }
}
