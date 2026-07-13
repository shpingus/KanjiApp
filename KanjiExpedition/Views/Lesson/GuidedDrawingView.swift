import SwiftUI

struct GuidedDrawingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let lesson: KanjiLesson
    let priorWritingMastery: Double
    let onComplete: (Double, Bool) -> Void

    @State private var templates: [StrokeTemplate]?
    @State private var completedStrokes: [[NormalizedPoint]] = []
    @State private var currentStroke: [NormalizedPoint] = []
    @State private var strokeScores: [Double] = []
    @State private var failedAttempts = 0
    @State private var usedGuide = false
    @State private var isGuideRevealed = false
    @State private var demonstrationProgress = 0.0
    @State private var demonstrationTask: Task<Void, Never>?

    init(lesson: KanjiLesson, priorWritingMastery: Double, onComplete: @escaping (Double, Bool) -> Void) {
        self.lesson = lesson
        self.priorWritingMastery = priorWritingMastery
        self.onComplete = onComplete
    }

    private var currentIndex: Int { completedStrokes.count }
    private var practiceMode: WritingPracticeMode { .mode(for: priorWritingMastery) }
    private var isGuideVisible: Bool {
        practiceMode == .guided || isGuideRevealed || failedAttempts > 0
    }
    private var guideOpacity: Double { isGuideVisible ? 0.48 : 0.06 }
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
        .sensoryFeedback(.error, trigger: failedAttempts)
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
                SectionEyebrow(text: practiceMode == .guided ? "Guided ink" : "Recall ink")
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
                    guideOpacity: guideOpacity,
                    showsStrokeNumber: isGuideVisible,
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
                        .foregroundStyle(failedAttempts > 0 ? ExpeditionTheme.vermilion : ExpeditionTheme.textTertiary)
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
            if practiceMode == .recall && !isGuideVisible {
                Button("Show guide", systemImage: "eye") {
                    withAnimation(.smooth(duration: 0.2)) {
                        isGuideRevealed = true
                    }
                }
                .buttonStyle(FieldToolButtonStyle())
            } else {
                Button("Watch stroke", systemImage: "play.circle.fill", action: demonstrateCurrentStroke)
                    .buttonStyle(FieldToolButtonStyle())
                    .accessibilityHint("Shows the correct direction for the current stroke")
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
                onComplete(averageScore, usedGuide)
            }
            .buttonStyle(VermilionButtonStyle())
        }
    }

    private var statusMessage: String {
        guard failedAttempts > 0 else {
            return isGuideVisible ? "Trace the highlighted stroke from its numbered start." : "Draw from memory. The guide is there when you need it."
        }
        return failedAttempts == 1
            ? "Guide visible: start at the numbered point."
            : "Guide brighter: follow its direction at your pace."
    }

    private func instruction(for templates: [StrokeTemplate], isComplete: Bool) -> String {
        if isComplete {
            return "Your hand now knows the order."
        }
        if practiceMode == .recall && !isGuideVisible {
            return "Write it from memory. Reveal the guide only if you need the next stroke."
        }
        let template = templates[currentIndex]
        return template.hint == StrokeTemplate.generatedGuidance
            ? generatedDirectionHint(for: template)
            : template.hint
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
                failedAttempts = 0
            }
        } else {
            withAnimation(.smooth(duration: 0.2)) {
                currentStroke = []
                failedAttempts += 1
                isGuideRevealed = true
            }
        }
    }

    private func acceptGuidedStroke(templates: [StrokeTemplate]) {
        guard currentIndex < templates.count else { return }
        usedGuide = true
        resetDemonstration()
        withAnimation(.smooth(duration: 0.24)) {
            completedStrokes.append(templates[currentIndex].points)
            strokeScores.append(0.62)
            currentStroke = []
            failedAttempts = 0
            isGuideRevealed = true
        }
    }

    private func undo() {
        guard !completedStrokes.isEmpty else { return }
        resetDemonstration()
        withAnimation(.smooth(duration: 0.2)) {
            completedStrokes.removeLast()
            strokeScores.removeLast()
            currentStroke = []
            isGuideRevealed = practiceMode == .guided
        }
    }

    private func reset() {
        resetDemonstration()
        withAnimation(.smooth(duration: 0.2)) {
            completedStrokes = []
            strokeScores = []
            currentStroke = []
            failedAttempts = 0
            isGuideRevealed = practiceMode == .guided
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
    let guideOpacity: Double
    let showsStrokeNumber: Bool
    let onChanged: ([NormalizedPoint]) -> Void
    let onEnded: ([NormalizedPoint]) -> Void
    let demonstrationProgress: Double

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                drawGrid(context: context, size: size)
                for (index, template) in templates.enumerated() {
                    let opacity: Double = index < currentIndex ? 0.05 : index == currentIndex ? guideOpacity : 0.10
                    let templatePath = path(for: template.points, in: size)
                    context.stroke(
                        templatePath,
                        with: .color(index == currentIndex ? ExpeditionTheme.vermilion.opacity(opacity) : ExpeditionTheme.ink.opacity(opacity)),
                        style: .init(lineWidth: index == currentIndex ? 10 : 7, lineCap: .round, lineJoin: .round, dash: index == currentIndex ? [7, 6] : [])
                    )
                    if index == currentIndex, demonstrationProgress > 0 {
                        context.stroke(
                            templatePath.trimmedPath(from: 0, to: CGFloat(demonstrationProgress)),
                            with: .color(ExpeditionTheme.vermilion.opacity(0.78)),
                            style: .init(lineWidth: 12, lineCap: .round, lineJoin: .round)
                        )
                    }
                    if showsStrokeNumber, index == currentIndex, let first = template.points.first {
                        let point = render(first, in: size)
                        context.draw(
                            Text("\(index + 1)").font(.caption2.bold()).foregroundStyle(ExpeditionTheme.vermilion),
                            at: CGPoint(x: point.x - 14, y: point.y - 14)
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
        .accessibilityLabel("Guided kanji writing canvas")
        .accessibilityValue(currentIndex >= templates.count ? "All strokes complete" : "Stroke \(currentIndex + 1) of \(templates.count)")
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
