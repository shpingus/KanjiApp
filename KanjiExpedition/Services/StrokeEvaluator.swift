import CoreGraphics
import Foundation

enum StrokeEvaluator {
    nonisolated static func score(user: [NormalizedPoint], target: [NormalizedPoint]) -> Double {
        guard user.count >= 2, target.count >= 2 else { return 0 }

        let userSamples = resample(user, count: 32)
        let targetSamples = resample(target, count: 32)
        let pairedDistance = zip(userSamples, targetSamples)
            .map { distance($0.0, $0.1) }
            .reduce(0, +) / Double(userSamples.count)
        let endpointDistance = (distance(userSamples[0], targetSamples[0])
            + distance(userSamples[userSamples.count - 1], targetSamples[targetSamples.count - 1])) / 2
        let reverseDistance = (distance(userSamples[0], targetSamples[targetSamples.count - 1])
            + distance(userSamples[userSamples.count - 1], targetSamples[0])) / 2
        let directionPenalty = reverseDistance < endpointDistance ? 0.35 : 0

        return max(0, min(1, 1 - pairedDistance * 1.65 - endpointDistance * 0.55 - directionPenalty))
    }

    nonisolated private static func resample(_ points: [NormalizedPoint], count: Int) -> [NormalizedPoint] {
        guard points.count > 1 else { return Array(repeating: points[0], count: count) }

        var cumulative = [0.0]
        for index in 1..<points.count {
            cumulative.append(cumulative[index - 1] + distance(points[index - 1], points[index]))
        }
        guard let total = cumulative.last, total > 0 else {
            return Array(repeating: points[0], count: count)
        }

        return (0..<count).map { sampleIndex in
            let desired = total * Double(sampleIndex) / Double(count - 1)
            let upper = cumulative.firstIndex(where: { $0 >= desired }) ?? cumulative.count - 1
            guard upper > 0 else { return points[0] }
            let lower = upper - 1
            let span = cumulative[upper] - cumulative[lower]
            let t = span == 0 ? 0 : (desired - cumulative[lower]) / span
            return NormalizedPoint(
                x: points[lower].x + (points[upper].x - points[lower].x) * t,
                y: points[lower].y + (points[upper].y - points[lower].y) * t
            )
        }
    }

    nonisolated private static func distance(_ lhs: NormalizedPoint, _ rhs: NormalizedPoint) -> Double {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}
