import SwiftUI

struct GuidedDrawingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let lesson: KanjiLesson
    let priorWritingMastery: Double?
    let priorWritingRecoveryTier: Int
    let initialWritingExperience: WritingExperience
    let onComplete: (WritingPracticeResult) -> Void

    @State private var templates: [StrokeTemplate]?
    @State private var completedStrokes: [[NormalizedPoint]] = []
    @State private var currentStroke: [NormalizedPoint] = []
    @State private var strokeScores: [Double] = []
    @State private var consecutiveFailedAttempts = 0
    @State private var failedStrokeAttempts = 0
    @State private var sessionRecoveryTier = 0
    @State private var usedGuide = false
    @State private var usedAssistedCompletion = false
    @State private var isManualFullGuideRevealed = false
    @State private var demonstrationProgress = 0.0
    @State private var demonstrationTask: Task<Void, Never>?

    init(
        lesson: KanjiLesson,
        priorWritingMastery: Double?,
        priorWritingRecoveryTier: Int,
        initialWritingExperience: WritingExperience,
        onComplete: @escaping (WritingPracticeResult) -> Void
    ) {
        self.lesson = lesson
        self.priorWritingMastery = priorWritingMastery
        self.priorWritingRecoveryTier = min(1, max(0, priorWritingRecoveryTier))
        self.initialWritingExperience = initialWritingExperience
        self.onComplete = onComplete
    }

    private var currentIndex: Int { completedStrokes.count }
    private var adaptivePracticeMode: WritingPracticeMode {
        .mode(
            for: priorWritingMastery,
            initialExperience: initialWritingExperience,
            recoveryTier: max(priorWritingRecoveryTier, sessionRecoveryTier)
        )
    }
    private var visiblePracticeMode: WritingPracticeMode {
        isManualFullGuideRevealed ? .fullStroke : adaptivePracticeMode
    }
    private var averageScore: Double {
        guard !strokeScores.isEmpty else { return 0 }
        return strokeScores.reduce(0, +) / Double(strokeScores.count)
    }

    var body: some View {
        Group {
            if let templates {
                practice(templates: templates)
            } else {
                strokeLibraryLoadingView
            }
        }
        .task(id: lesson.id) {
            let libraryTemplates = await BundledLearningResources.shared.strokeTemplates(
                for: lesson.kanji,
                hints: lesson.strokes.map(\.hint)
            )
            guard !Task.isCancelled else { return }
            templates = libraryTemplates ?? lesson.strokes
        }
        .sensoryFeedback(.success, trigger: completedStrokes.count)
        .sensoryFeedback(.error, trigger: failedStrokeAttempts)
        .onDisappear { demonstrationTask?.cancel() }
    }

    private func practice(templates: [StrokeTemplate]) -> some View {
        let isComplete = currentIndex == templates.count

        return GeometryReader { proxy in
            let isTight = proxy.size.height < 590
            let canvasLimit: CGFloat = isComplete ? (isTight ? 226 : 252) : (isTight ? 244 : 278)
            let canvasSide = min(
                proxy.size.width - 40,
                max(220, min(canvasLimit, proxy.size.height * (isComplete ? 0.42 : 0.46)))
            )

            VStack(spacing: isTight ? 8 : 12) {
                Spacer(minLength: isTight ? 4 : 8)
                SectionEyebrow(text: visiblePracticeMode.eyebrow)
                Text(isComplete ? "The shape is complete" : "Stroke \(currentIndex + 1) of \(templates.count)")
                    .font(.system(.title, design: .serif, weight: .bold))
                    .foregroundStyle(ExpeditionTheme.textPrimary)
                    .multilineTextAlignment(.center)
                Text(instruction(for: templates, isComplete: isComplete))
                    .font(.caption)
                    .foregroundStyle(ExpeditionTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)

                DrawingCanvas(
                    templates: templates,
                    completedStrokes: completedStrokes,
                    currentStroke: currentStroke,
                    currentIndex: currentIndex,
                    practiceMode: visiblePracticeMode,
                    onChanged: { currentStroke = $0 },
                    onEnded: { evaluateCurrentStroke($0, templates: templates) },
                    demonstrationProgress: demonstrationProgress
                )
                .frame(width: canvasSide, height: canvasSide)
                .overlay(alignment: .topTrailing) {
                    JapaneseAudioButton(text: lesson.kanji) {
                        JapaneseAudioIndicator(text: lesson.kanji)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ExpeditionTheme.vermilion)
                            .frame(width: 38, height: 38)
                            .background(ExpeditionTheme.raisedPaper)
                            .overlay { Circle().stroke(ExpeditionTheme.border) }
                            .clipShape(Circle())
                    }
                    .padding(8)
                }

                HStack(spacing: 8) {
                    Button("Undo", systemImage: "arrow.uturn.backward") { undo() }
                        .disabled(completedStrokes.isEmpty)
                    Button("Reset", systemImage: "trash") { reset() }
                }
                .buttonStyle(FieldToolButtonStyle())

                if isComplete {
                    completionDock
                } else {
                    helpDock(templates: templates)
                    Text(statusMessage)
                        .font(.caption2)
                        .foregroundStyle(consecutiveFailedAttempts > 0 ? ExpeditionTheme.vermilion : ExpeditionTheme.textTertiary)
                        .multilineTextAlignment(.center)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, isTight ? 10 : 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var strokeLibraryLoadingView: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 58)
            SectionEyebrow(text: "Preparing ink")
            ProgressView()
                .tint(ExpeditionTheme.vermilion)
                .controlSize(.large)
            Text("Setting out the stroke guide…")
                .font(.system(.title3, design: .serif, weight: .bold))
                .foregroundStyle(ExpeditionTheme.textPrimary)
            Text("The writing board will be ready in a moment.")
                .foregroundStyle(ExpeditionTheme.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }

    private func helpDock(templates: [StrokeTemplate]) -> some View {
        HStack(spacing: 8) {
            if visiblePracticeMode == .fullStroke {
                Button("Watch stroke", systemImage: "play.circle.fill", action: demonstrateCurrentStroke)
                    .buttonStyle(FieldToolButtonStyle())
                    .accessibilityHint("Shows the correct direction for the current stroke")
            } else {
                Button("Show full guide", systemImage: "eye") {
                    withAnimation(.smooth(duration: 0.2)) {
                        isManualFullGuideRevealed = true
                        usedGuide = true
                    }
                }
                .buttonStyle(FieldToolButtonStyle())
            }

            Button("Complete stroke", systemImage: "sparkles") {
                acceptGuidedStroke(templates: templates)
            }
            .buttonStyle(FieldToolButtonStyle(accent: ExpeditionTheme.vermilion))
            .accessibilityHint("Accessible alternative to drawing the current stroke")
        }
    }

    private var completionDock: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Stroke accuracy")
                Spacer()
                Text(averageScore, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(ExpeditionTheme.textSecondary)
            ThinProgressBar(progress: averageScore, tint: ExpeditionTheme.matcha)
            Button("Continue to the platform", systemImage: "arrow.right") {
                onComplete(
                    WritingPracticeResult(
                        score: averageScore,
                        usedGuide: usedGuide,
                        usedAssistedCompletion: usedAssistedCompletion,
                        failedStrokeAttempts: failedStrokeAttempts
                    )
                )
            }
            .buttonStyle(VermilionButtonStyle())
        }
    }

    private var statusMessage: String {
        if sessionRecoveryTier > 0 {
            return "The next strokes are one step more visible. Keep going at your pace."
        }
        guard consecutiveFailedAttempts > 0 else {
            return visiblePracticeMode == .recall
                ? "Draw from memory. A full guide is available if you need it."
                : "Use the clue, then finish the stroke in your own hand."
        }
        return "Try the same stroke again. The next clue is waiting when you need it."
    }

    private func instruction(for templates: [StrokeTemplate], isComplete: Bool) -> String {
        if isComplete {
            return "Your hand now knows the order."
        }
        let template = templates[currentIndex]
        switch visiblePracticeMode {
        case .fullStroke:
            return template.hint == StrokeTemplate.generatedGuidance
                ? generatedDirectionHint(for: template)
                : template.hint
        case .partialStroke:
            return "Follow the visible opening, then finish the stroke from memory."
        case .startPoint:
            return "Begin at the marked point, then draw the stroke from memory."
        case .recall:
            return "Write the next stroke from memory."
        }
    }

    private func evaluateCurrentStroke(_ points: [NormalizedPoint], templates: [StrokeTemplate]) {
        guard currentIndex < templates.count else { return }
        let score = StrokeEvaluator.score(user: points, target: templates[currentIndex].points)
        if score >= 0.48 {
            resetDemonstration()
            withAnimation(.smooth(duration: 0.24)) {
                completedStrokes.append(points)
                strokeScores.append(score)
                currentStroke = []
                consecutiveFailedAttempts = 0
            }
        } else {
            withAnimation(.smooth(duration: 0.2)) {
                currentStroke = []
                consecutiveFailedAttempts += 1
                failedStrokeAttempts += 1
                if failedStrokeAttempts >= 2 {
                    sessionRecoveryTier = 1
                }
            }
        }
    }

    private func acceptGuidedStroke(templates: [StrokeTemplate]) {
        guard currentIndex < templates.count else { return }
        usedGuide = true
        usedAssistedCompletion = true
        resetDemonstration()
        withAnimation(.smooth(duration: 0.24)) {
            completedStrokes.append(templates[currentIndex].points)
            strokeScores.append(0.62)
            currentStroke = []
            consecutiveFailedAttempts = 0
        }
    }

    private func undo() {
        guard !completedStrokes.isEmpty else { return }
        resetDemonstration()
        withAnimation(.smooth(duration: 0.2)) {
            completedStrokes.removeLast()
            strokeScores.removeLast()
            currentStroke = []
        }
    }

    private func reset() {
        resetDemonstration()
        withAnimation(.smooth(duration: 0.2)) {
            completedStrokes = []
            strokeScores = []
            currentStroke = []
            consecutiveFailedAttempts = 0
            isManualFullGuideRevealed = false
        }
    }

    private func demonstrateCurrentStroke() {
        demonstrationTask?.cancel()
        demonstrationProgress = 0
        guard !reduceMotion else {
            demonstrationProgress = 1
            return
        }

        demonstrationTask = Task { @MainActor in
            await Task.yield()
            guard !Task.isCancelled else { return }
            withAnimation(.linear(duration: 0.82)) {
                demonstrationProgress = 1
            }
            try? await Task.sleep(for: .seconds(0.7))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.18)) {
                demonstrationProgress = 0
            }
        }
    }

    private func resetDemonstration() {
        demonstrationTask?.cancel()
        demonstrationTask = nil
        demonstrationProgress = 0
    }

    private func generatedDirectionHint(for template: StrokeTemplate) -> String {
        guard let start = template.points.first, let end = template.points.last else {
            return StrokeTemplate.generatedGuidance
        }
        let horizontal = end.x - start.x
        let vertical = end.y - start.y
        let horizontalMagnitude = abs(horizontal)
        let verticalMagnitude = abs(vertical)

        if verticalMagnitude > horizontalMagnitude * 1.4 {
            return vertical > 0
                ? "Trace downward from the numbered start."
                : "Trace upward from the numbered start."
        }
        if horizontalMagnitude > verticalMagnitude * 1.4 {
            return horizontal > 0
                ? "Draw from left to right along the guide."
                : "Draw from right to left along the guide."
        }
        if horizontal >= 0, vertical >= 0 {
            return "Follow the curve down and right."
        }
        if horizontal < 0, vertical >= 0 {
            return "Follow the curve down and left."
        }
        if horizontal >= 0 {
            return "Follow the curve up and right."
        }
        return "Follow the curve up and left."
    }
}

private struct DrawingCanvas: View {
    let templates: [StrokeTemplate]
    let completedStrokes: [[NormalizedPoint]]
    let currentStroke: [NormalizedPoint]
    let currentIndex: Int
    let practiceMode: WritingPracticeMode
    let onChanged: ([NormalizedPoint]) -> Void
    let onEnded: ([NormalizedPoint]) -> Void
    let demonstrationProgress: Double

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                drawGrid(context: context, size: size)
                if currentIndex < templates.count {
                    let template = templates[currentIndex]
                    let templatePath = path(for: template.points, in: size)
                    switch practiceMode {
                    case .fullStroke:
                        context.stroke(
                            templatePath,
                            with: .color(ExpeditionTheme.vermilion.opacity(0.48)),
                            style: .init(lineWidth: 10, lineCap: .round, lineJoin: .round, dash: [7, 6])
                        )
                        if let first = template.points.first {
                            drawStartMarker(
                                context: context,
                                point: render(first, in: size),
                                label: "\(currentIndex + 1)"
                            )
                        }
                    case .partialStroke:
                        context.stroke(
                            templatePath.trimmedPath(from: 0, to: 0.42),
                            with: .color(ExpeditionTheme.vermilion.opacity(0.58)),
                            style: .init(lineWidth: 10, lineCap: .round, lineJoin: .round)
                        )
                        if let first = template.points.first {
                            drawStartMarker(context: context, point: render(first, in: size))
                        }
                    case .startPoint:
                        if let first = template.points.first {
                            drawStartMarker(context: context, point: render(first, in: size))
                        }
                    case .recall:
                        break
                    }

                    if demonstrationProgress > 0 {
                        context.stroke(
                            templatePath.trimmedPath(from: 0, to: CGFloat(demonstrationProgress)),
                            with: .color(ExpeditionTheme.vermilion.opacity(0.78)),
                            style: .init(lineWidth: 12, lineCap: .round, lineJoin: .round)
                        )
                    }
                }
                for stroke in completedStrokes {
                    context.stroke(path(for: stroke, in: size), with: .color(ExpeditionTheme.ink), style: .init(lineWidth: 13, lineCap: .round, lineJoin: .round))
                }
                if currentStroke.count > 1 {
                    context.stroke(path(for: currentStroke, in: size), with: .color(ExpeditionTheme.indigo), style: .init(lineWidth: 13, lineCap: .round, lineJoin: .round))
                }
            }
            .background(ExpeditionTheme.raisedPaper)
            .overlay { RoundedRectangle(cornerRadius: 28).stroke(ExpeditionTheme.border) }
            .clipShape(.rect(cornerRadius: 28))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let point = normalized(value.location, in: proxy.size)
                        var updated = currentStroke
                        updated.append(point)
                        onChanged(updated)
                    }
                    .onEnded { value in
                        var final = currentStroke
                        final.append(normalized(value.location, in: proxy.size))
                        onEnded(final)
                    }
            )
        }
        .accessibilityElement()
        .accessibilityLabel("Kanji writing canvas")
        .accessibilityValue(currentIndex >= templates.count ? "All strokes complete" : "Stroke \(currentIndex + 1) of \(templates.count)")
        .accessibilityHint("Current assistance: \(practiceMode.accessibilityDescription)")
    }

    private func drawGrid(context: GraphicsContext, size: CGSize) {
        var grid = Path()
        grid.move(to: CGPoint(x: size.width / 2, y: 20))
        grid.addLine(to: CGPoint(x: size.width / 2, y: size.height - 20))
        grid.move(to: CGPoint(x: 20, y: size.height / 2))
        grid.addLine(to: CGPoint(x: size.width - 20, y: size.height / 2))
        grid.addRect(CGRect(x: 18, y: 18, width: size.width - 36, height: size.height - 36))
        context.stroke(grid, with: .color(ExpeditionTheme.ink.opacity(0.07)), style: .init(lineWidth: 1, dash: [5, 6]))
    }

    private func drawStartMarker(context: GraphicsContext, point: CGPoint, label: String? = nil) {
        let outer = Path(ellipseIn: CGRect(x: point.x - 10, y: point.y - 10, width: 20, height: 20))
        context.fill(outer, with: .color(ExpeditionTheme.raisedPaper))
        context.stroke(outer, with: .color(ExpeditionTheme.vermilion), lineWidth: 2.5)

        if let label {
            context.draw(
                Text(label).font(.caption2.bold()).foregroundStyle(ExpeditionTheme.vermilion),
                at: point
            )
        } else {
            let inner = Path(ellipseIn: CGRect(x: point.x - 3.5, y: point.y - 3.5, width: 7, height: 7))
            context.fill(inner, with: .color(ExpeditionTheme.vermilion))
        }
    }

    private func path(for points: [NormalizedPoint], in size: CGSize) -> Path {
        var result = Path()
        guard let first = points.first else { return result }
        result.move(to: render(first, in: size))
        for point in points.dropFirst() {
            result.addLine(to: render(point, in: size))
        }
        return result
    }

    private func render(_ point: NormalizedPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }

    private func normalized(_ point: CGPoint, in size: CGSize) -> NormalizedPoint {
        NormalizedPoint(
            x: max(0, min(1, point.x / size.width)),
            y: max(0, min(1, point.y / size.height))
        )
    }
}
