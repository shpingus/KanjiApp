import AVFoundation
import Observation

@MainActor
@Observable
final class AudioCoach {
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var lastSpokenText = ""

    func speak(_ text: String, slowly: Bool = false) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "ja-JP")
        utterance.rate = slowly ? 0.34 : 0.46
        utterance.pitchMultiplier = 1.02
        utterance.preUtteranceDelay = 0.08
        lastSpokenText = text
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

