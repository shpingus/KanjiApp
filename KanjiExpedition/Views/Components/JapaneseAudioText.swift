import SwiftUI

nonisolated struct JapaneseTextToken: Equatable, Sendable {
    let text: String
    let isJapanese: Bool
}

nonisolated enum JapaneseTextAudio {
    static let linkScheme = "kanji-audio"

    static func tokens(in text: String) -> [JapaneseTextToken] {
        guard !text.isEmpty else { return [] }

        var result: [JapaneseTextToken] = []
        var current = ""
        var currentIsJapanese: Bool?

        for character in text {
            let isJapanese = character.unicodeScalars.contains(where: isJapaneseScalar)
            if let currentIsJapanese, currentIsJapanese != isJapanese {
                result.append(JapaneseTextToken(text: current, isJapanese: currentIsJapanese))
                current = ""
            }
            currentIsJapanese = isJapanese
            current.append(character)
        }

        if let currentIsJapanese, !current.isEmpty {
            result.append(JapaneseTextToken(text: current, isJapanese: currentIsJapanese))
        }
        return result
    }

    static func japaneseRuns(in text: String) -> [String] {
        tokens(in: text).filter(\.isJapanese).map(\.text)
    }

    static func link(for text: String) -> URL? {
        var components = URLComponents()
        components.scheme = linkScheme
        components.host = "play"
        components.queryItems = [URLQueryItem(name: "text", value: text)]
        return components.url
    }

    static func text(from link: URL) -> String? {
        guard link.scheme == linkScheme,
              link.host == "play",
              let components = URLComponents(url: link, resolvingAgainstBaseURL: false)
        else {
            return nil
        }
        return components.queryItems?.first(where: { $0.name == "text" })?.value
    }

    private static func isJapaneseScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x3000...0x303F, // Japanese punctuation and iteration marks
             0x3040...0x309F, // Hiragana
             0x30A0...0x30FF, // Katakana
             0x31F0...0x31FF, // Katakana phonetic extensions
             0x3400...0x4DBF, // CJK Extension A
             0x4E00...0x9FFF, // CJK Unified Ideographs
             0xF900...0xFAFF, // CJK compatibility ideographs
             0x20000...0x2FA1F: // Supplementary CJK ideographs
            true
        default:
            false
        }
    }
}

struct JapaneseAudioButton<Label: View>: View {
    @Environment(AudioCoach.self) private var audioCoach

    let text: String
    @ViewBuilder let label: Label

    init(text: String, @ViewBuilder label: () -> Label) {
        self.text = text
        self.label = label()
    }

    var body: some View {
        Button {
            audioCoach.play(text)
        } label: {
            label
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play \(text)")
        .accessibilityHint("Plays the Japanese pronunciation")
    }
}

struct JapaneseAudioIndicator: View {
    @Environment(AudioCoach.self) private var audioCoach

    let text: String

    var body: some View {
        Image(systemName: audioCoach.isPlaying(text) ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
            .contentTransition(.symbolEffect(.replace))
            .accessibilityHidden(true)
    }
}

struct JapaneseInlineAudioText: View {
    @Environment(AudioCoach.self) private var audioCoach

    let text: String

    var body: some View {
        Text(attributedText)
            .environment(\.openURL, OpenURLAction { url in
                guard let text = JapaneseTextAudio.text(from: url) else {
                    return .systemAction
                }
                audioCoach.play(text)
                return .handled
            })
    }

    private var attributedText: AttributedString {
        var result = AttributedString()
        for token in JapaneseTextAudio.tokens(in: text) {
            var segment = AttributedString(token.text)
            if token.isJapanese {
                segment.link = JapaneseTextAudio.link(for: token.text)
                segment.foregroundColor = ExpeditionTheme.vermilion
                segment.underlineStyle = Text.LineStyle(pattern: .dot, color: ExpeditionTheme.vermilion.opacity(0.55))
            }
            result.append(segment)
        }
        return result
    }
}
