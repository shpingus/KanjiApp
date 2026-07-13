import SwiftUI

struct SectionEyebrow: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.bold))
            .tracking(1.6)
            .foregroundStyle(ExpeditionTheme.vermilion)
    }
}

struct ThinProgressBar: View {
    let progress: Double
    var tint: Color = ExpeditionTheme.vermilion

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(ExpeditionTheme.ink.opacity(0.09))
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * max(0, min(1, progress)))
            }
        }
        .frame(height: 7)
        .accessibilityElement()
        .accessibilityLabel("Progress")
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

struct StatPill: View {
    let symbol: String
    let text: String

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(ExpeditionTheme.inkSecondary)
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(ExpeditionTheme.insetPaper.opacity(0.75))
            .clipShape(Capsule())
    }
}

struct MasterySeal: View {
    let values: [Double]
    var size: CGFloat = 54

    private var paddedValues: [Double] {
        Array((values + [0, 0, 0, 0]).prefix(4))
    }

    var body: some View {
        Canvas { context, canvasSize in
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let radius = min(canvasSize.width, canvasSize.height) / 2 - 4
            for (index, value) in paddedValues.enumerated() {
                let start = Angle.degrees(Double(index) * 90 - 88)
                let end = Angle.degrees(Double(index + 1) * 90 - 92)
                var base = Path()
                base.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
                context.stroke(base, with: .color(ExpeditionTheme.ink.opacity(0.10)), style: .init(lineWidth: 6, lineCap: .round))

                var filled = Path()
                let span = (end.degrees - start.degrees) * max(0, min(1, value))
                filled.addArc(center: center, radius: radius, startAngle: start, endAngle: .degrees(start.degrees + span), clockwise: false)
                context.stroke(filled, with: .color(ExpeditionTheme.vermilion), style: .init(lineWidth: 6, lineCap: .round))
            }
            let stampRect = CGRect(x: center.x - 12, y: center.y - 12, width: 24, height: 24)
            context.stroke(Path(ellipseIn: stampRect), with: .color(ExpeditionTheme.vermilion.opacity(0.55)), lineWidth: 1)
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel("Mastery seal")
        .accessibilityValue(Text(paddedValues.reduce(0, +) / 4, format: .percent.precision(.fractionLength(0))))
    }
}

struct ComprehensionReveal: View {
    let progress: Double
    let readableKanji: [String]
    let readableCount: Int

    var body: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("THE WORLD IS CLEARING")
                    .font(.caption2.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(ExpeditionTheme.inkTertiary)
                if readableKanji.isEmpty {
                    Text("The first sign is waiting.")
                        .font(.system(.title3, design: .serif, weight: .semibold))
                        .foregroundStyle(ExpeditionTheme.ink)
                } else {
                    HStack(spacing: 12) {
                        ForEach(readableKanji, id: \.self) { kanji in
                            JapaneseAudioButton(text: kanji) {
                                HStack(spacing: 4) {
                                    Text(kanji)
                                    JapaneseAudioIndicator(text: kanji)
                                        .font(.caption2)
                                }
                            }
                        }
                    }
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .foregroundStyle(ExpeditionTheme.ink)
                }
                Text(readableCount == 1 ? "One sign is now readable without help." : "\(readableCount) signs are now readable without help.")
                    .font(.footnote)
                    .foregroundStyle(ExpeditionTheme.inkSecondary)
            }
            Spacer(minLength: 0)
            MasterySeal(values: [progress, progress * 0.86, progress * 0.72, progress * 0.64])
        }
        .inkCard()
    }
}

struct RouteNode: View {
    enum State {
        case complete
        case current
        case locked
    }

    let number: Int
    let title: String
    let subtitle: String
    let state: State

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(fillColor)
                    .frame(width: state == .current ? 62 : 48, height: state == .current ? 62 : 48)
                    .overlay { Circle().stroke(strokeColor, lineWidth: state == .current ? 2 : 1) }
                Image(systemName: symbol)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(symbolColor)
            }
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(ExpeditionTheme.textPrimary)
            JapaneseInlineAudioText(text: subtitle)
                .font(.caption2)
                .foregroundStyle(ExpeditionTheme.textTertiary)
        }
        .frame(width: 92)
        .accessibilityElement(children: .contain)
    }

    private var fillColor: Color {
        switch state {
        case .complete: ExpeditionTheme.indigo
        case .current: ExpeditionTheme.raisedPaper
        case .locked: ExpeditionTheme.insetPaper
        }
    }

    private var strokeColor: Color {
        state == .current ? ExpeditionTheme.vermilion : ExpeditionTheme.border
    }

    private var symbolColor: Color {
        state == .complete ? ExpeditionTheme.onIndigo : state == .current ? ExpeditionTheme.vermilion : ExpeditionTheme.textTertiary
    }

    private var symbol: String {
        switch state {
        case .complete: "checkmark"
        case .current: "figure.walk"
        case .locked: "lock.fill"
        }
    }
}

struct StampView: View {
    let kanji: String
    let caption: String
    var size: CGFloat = 116

    var body: some View {
        ZStack {
            Circle()
                .stroke(ExpeditionTheme.vermilion, style: .init(lineWidth: 4, dash: [3, 3]))
            Circle()
                .stroke(ExpeditionTheme.vermilion.opacity(0.55), lineWidth: 1)
                .padding(8)
            VStack(spacing: 0) {
                JapaneseAudioButton(text: kanji) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(kanji)
                        JapaneseAudioIndicator(text: kanji)
                            .font(.system(size: max(8, size * 0.09), weight: .bold))
                    }
                }
                .font(.system(size: size * 0.44, weight: .bold, design: .serif))
                Text(caption.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.1)
            }
            .foregroundStyle(ExpeditionTheme.vermilion)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-5))
        .accessibilityElement(children: .contain)
    }
}

struct WaveformView: View {
    let isActive: Bool

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<9, id: \.self) { index in
                Capsule()
                    .fill(ExpeditionTheme.indigo)
                    .frame(width: 4, height: isActive ? activeHeight(index) : 10)
                    .animation(.smooth(duration: 0.24).delay(Double(index) * 0.025), value: isActive)
            }
        }
        .frame(height: 42)
        .accessibilityHidden(true)
    }

    private func activeHeight(_ index: Int) -> CGFloat {
        [18, 30, 22, 38, 28, 36, 20, 32, 16][index]
    }
}

struct ExpeditionTabBar: View {
    @Binding var selection: AppModel.Section

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppModel.Section.allCases) { section in
                Button {
                    withAnimation(.smooth(duration: 0.28)) {
                        selection = section
                    }
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: section.symbol)
                            .font(.body.weight(.semibold))
                        Text(section.title)
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(selection == section ? ExpeditionTheme.vermilion : ExpeditionTheme.inkTertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .frame(minHeight: 52)
                    .background {
                        if selection == section {
                            Capsule()
                                .fill(ExpeditionTheme.vermilion.opacity(0.08))
                                .padding(.horizontal, 12)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == section ? .isSelected : [])
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .background(ExpeditionTheme.raisedPaper)
        .overlay(alignment: .top) { Rectangle().fill(ExpeditionTheme.softBorder).frame(height: 1) }
    }
}
