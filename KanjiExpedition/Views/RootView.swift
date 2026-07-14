import Foundation
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var players: [PlayerProgress]
    @Query private var masteries: [KanjiMastery]

    var body: some View {
        Group {
            if let player = players.first {
                if needsOnboarding(for: player) {
                    OnboardingFlowView(player: player)
                        .transition(.opacity)
                } else {
                    MainShellView(player: player, masteries: masteries)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            } else {
                ZStack {
                    PaperBackground()
                    ProgressView("Opening your field journal…")
                        .tint(ExpeditionTheme.vermilion)
                        .foregroundStyle(ExpeditionTheme.inkSecondary)
                }
                .task { createPlayerIfNeeded() }
            }
        }
        // The manifest is small enough to warm after the first frame, while
        // keeping launch free of synchronous file I/O and JSON decoding.
        .task(priority: .utility) {
            await BundledLearningResources.shared.preloadAudioManifest()
        }
    }

    private func createPlayerIfNeeded() {
        guard players.isEmpty else { return }
        modelContext.insert(PlayerProgress())
        try? modelContext.save()
    }

    private func needsOnboarding(for player: PlayerProgress) -> Bool {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--skip-onboarding") {
            return false
        }
        #endif
        return player.learningGoal == nil
    }
}

private struct MainShellView: View {
    @Environment(AppModel.self) private var appModel
    let player: PlayerProgress
    let masteries: [KanjiMastery]

    var body: some View {
        @Bindable var appModel = appModel

        ZStack {
            PaperBackground()
            selectedContent
                .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ExpeditionTabBar(selection: $appModel.selectedSection)
        }
        .fullScreenCover(item: $appModel.activeLesson) { lesson in
            let mastery = masteries.first(where: { $0.kanjiID == lesson.id })
            LessonFlowView(
                player: player,
                lesson: lesson,
                priorWritingMastery: mastery?.writing,
                priorWritingRecoveryTier: mastery?.boundedWritingRecoveryTier ?? 0,
                initialWritingExperience: player.initialWritingExperience
            )
                .interactiveDismissDisabled()
        }
    }

    @ViewBuilder
    private var selectedContent: some View {
        switch appModel.selectedSection {
        case .expedition:
            ExpeditionHomeView(player: player, masteries: masteries)
        case .passport:
            PassportView(player: player, masteries: masteries)
        case .goals:
            GoalsView(player: player)
        }
    }
}
