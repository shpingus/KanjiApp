import SwiftData
import SwiftUI

@main
struct KanjiExpeditionApp: App {
    @State private var appModel = AppModel()
    @State private var audioCoach = AudioCoach()

    init() {
        PreloadedKanjiLibrary.preload()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
                .environment(audioCoach)
        }
        .modelContainer(for: [PlayerProgress.self, KanjiMastery.self, PracticeAttempt.self])
    }
}
