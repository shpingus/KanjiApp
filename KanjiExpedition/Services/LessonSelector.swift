import Foundation

nonisolated struct MasterySnapshot: Equatable, Sendable {
    let kanjiID: String
    let average: Double
    let nextReview: Date
    let totalAttempts: Int
}

nonisolated struct LessonSelection: Equatable, Sendable {
    enum Reason: Equatable, Sendable {
        case dueReview
        case goalPath(LearningGoal)
        case strengthenWeakness

        var title: String {
            switch self {
            case .dueReview: "Due review"
            case .goalPath(let goal): goal.selectionReason
            case .strengthenWeakness: "Weak skill"
            }
        }

        var symbol: String {
            switch self {
            case .dueReview: "clock.badge.exclamationmark.fill"
            case .goalPath(let goal): goal.symbol
            case .strengthenWeakness: "scope"
            }
        }
    }

    let lesson: KanjiLesson
    let reason: Reason
}

enum LessonSelector {
    nonisolated static func select(
        lessons: [KanjiLesson],
        masteries: [MasterySnapshot],
        goal: LearningGoal,
        now: Date = .now
    ) -> LessonSelection? {
        guard !lessons.isEmpty else { return nil }
        let lessonByID = Dictionary(uniqueKeysWithValues: lessons.map { ($0.id, $0) })

        let due = masteries
            .filter { $0.totalAttempts > 0 && $0.nextReview <= now && lessonByID[$0.kanjiID] != nil }
            .sorted {
                if $0.nextReview != $1.nextReview { return $0.nextReview < $1.nextReview }
                return $0.average < $1.average
            }
        if let mastery = due.first, let lesson = lessonByID[mastery.kanjiID] {
            return LessonSelection(lesson: lesson, reason: .dueReview)
        }

        let studiedIDs = Set(masteries.filter { $0.totalAttempts > 0 }.map(\.kanjiID))
        let newLessons = lessons.enumerated().filter { !studiedIDs.contains($0.element.id) }
        if let candidate = newLessons.max(by: { lhs, rhs in
            noveltyScore(lhs.element, index: lhs.offset, goal: goal, count: lessons.count)
                < noveltyScore(rhs.element, index: rhs.offset, goal: goal, count: lessons.count)
        }) {
            return LessonSelection(lesson: candidate.element, reason: .goalPath(goal))
        }

        let weakest = masteries
            .filter { lessonByID[$0.kanjiID] != nil }
            .min { $0.average < $1.average }
        if let weakest, let lesson = lessonByID[weakest.kanjiID] {
            return LessonSelection(lesson: lesson, reason: .strengthenWeakness)
        }

        return LessonSelection(lesson: lessons[0], reason: .goalPath(goal))
    }

    private nonisolated static func noveltyScore(
        _ lesson: KanjiLesson,
        index: Int,
        goal: LearningGoal,
        count: Int
    ) -> Double {
        let goalFit = lesson.affinity.score(for: goal)
        let routeContinuity = Double(count - index) * 0.035
        return goalFit + routeContinuity
    }
}

extension KanjiMastery {
    var snapshot: MasterySnapshot {
        MasterySnapshot(
            kanjiID: kanjiID,
            average: average,
            nextReview: nextReview,
            totalAttempts: totalAttempts
        )
    }
}
