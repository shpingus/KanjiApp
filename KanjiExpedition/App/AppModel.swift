import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    enum Section: String, CaseIterable, Identifiable {
        case expedition
        case passport
        case goals

        var id: String { rawValue }

        var title: String {
            switch self {
            case .expedition: "Expedition"
            case .passport: "Passport"
            case .goals: "Route"
            }
        }

        var symbol: String {
            switch self {
            case .expedition: "map.fill"
            case .passport: "book.closed.fill"
            case .goals: "slider.horizontal.3"
            }
        }
    }

    var selectedSection: Section = .expedition
    var activeLesson: KanjiLesson?

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--section=passport") {
            selectedSection = .passport
        } else if ProcessInfo.processInfo.arguments.contains("--section=goals") {
            selectedSection = .goals
        }
        if ProcessInfo.processInfo.arguments.contains("--start-lesson") {
            let lessonID = ProcessInfo.processInfo.arguments
                .first(where: { $0.hasPrefix("--lesson-id=") })?
                .replacingOccurrences(of: "--lesson-id=", with: "")
            activeLesson = KanjiCatalog.stationDistrict.first(where: { $0.id == lessonID }) ?? .day
        }
        #endif
    }

    func begin(_ lesson: KanjiLesson) {
        activeLesson = lesson
    }
}
