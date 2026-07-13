import SwiftData
import SwiftUI

@main
struct KanjiExpeditionApp: App {
    @State private var appModel = AppModel()

    init() {
        PreloadedKanjiLibrary.preload()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
        }
        .modelContainer(for: [PlayerProgress.self, KanjiMastery.self, PracticeAttempt.self])
    }
}
