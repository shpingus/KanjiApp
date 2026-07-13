import SwiftData
import SwiftUI

@main
struct KanjiExpeditionApp: App {
    @State private var appModel = AppModel()
    @State private var audioCoach = AudioCoach()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
                .environment(audioCoach)
                // The journal uses intentionally light, fixed paper surfaces. Without
                // this, system Dark Mode turns unstyled SwiftUI labels white on paper.
                .preferredColorScheme(.light)
        }
        .modelContainer(for: [PlayerProgress.self, KanjiMastery.self, PracticeAttempt.self])
    }
}
