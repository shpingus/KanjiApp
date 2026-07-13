import AVFoundation
import Foundation
import Observation

nonisolated struct JapaneseAudioManifest: Decodable, Sendable {
    struct Voice: Decodable, Sendable {
        let name: String
        let speechRate: Int
    }

    struct Audit: Decodable, Sendable {
        let japaneseCatalogStringCount: Int
        let authoredKanjiReadingCount: Int
        let entryCount: Int
        let totalAudioBytes: Int
    }

    struct Entry: Decodable, Sendable {
        let file: String
        let spokenText: String
        let byteCount: Int
        let sha256: String
    }

    let schemaVersion: Int
    let locale: String
    let authoredReadingsSHA256: String
    let voice: Voice
    let audit: Audit
    let entries: [String: Entry]
}

nonisolated enum JapaneseAudioLibraryError: LocalizedError, Equatable {
    case unsupportedSchema(Int)
    case countMismatch(expected: Int, actual: Int)

    var errorDescription: String? {
        switch self {
        case .unsupportedSchema(let version):
            "Unsupported Japanese audio manifest schema \(version)."
        case .countMismatch(let expected, let actual):
            "Expected \(expected) Japanese audio entries, found \(actual)."
        }
    }
}

nonisolated enum JapaneseAudioLibrary {
    static func load(from url: URL) throws -> JapaneseAudioManifest {
        let manifest = try JSONDecoder().decode(JapaneseAudioManifest.self, from: Data(contentsOf: url))
        guard manifest.schemaVersion == 1 else {
            throw JapaneseAudioLibraryError.unsupportedSchema(manifest.schemaVersion)
        }
        guard manifest.audit.entryCount == manifest.entries.count else {
            throw JapaneseAudioLibraryError.countMismatch(
                expected: manifest.audit.entryCount,
                actual: manifest.entries.count
            )
        }
        return manifest
    }

    static func bundledManifestURL(in bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: "japanese_audio_manifest", withExtension: "json", subdirectory: "Audio")
            ?? bundle.url(forResource: "japanese_audio_manifest", withExtension: "json")
    }

    static func bundledAudioURL(fileName: String, in bundle: Bundle = .main) -> URL? {
        let fileURL = URL(fileURLWithPath: fileName)
        let name = fileURL.deletingPathExtension().lastPathComponent
        let fileExtension = fileURL.pathExtension
        return bundle.url(forResource: name, withExtension: fileExtension, subdirectory: "Audio")
            ?? bundle.url(forResource: name, withExtension: fileExtension)
    }
}

@MainActor
@Observable
final class AudioCoach {
    @ObservationIgnored private let bundle: Bundle
    @ObservationIgnored private let resources: BundledLearningResources
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var retiringPlayers: [AVAudioPlayer] = []
    @ObservationIgnored private var playbackTask: Task<Void, Never>?
    @ObservationIgnored private var completionTask: Task<Void, Never>?
    @ObservationIgnored private var deactivationTask: Task<Void, Never>?

    private(set) var activeText: String?
    private(set) var isPlayingAudio = false
    private(set) var lastPlayedText = ""
    private(set) var lastPlaybackError: String?

    init(bundle: Bundle = .main, resources: BundledLearningResources = .shared) {
        self.bundle = bundle
        self.resources = resources
    }

    func play(_ text: String) {
        deactivationTask?.cancel()
        deactivationTask = nil
        stop(deactivateSession: false)
        lastPlaybackError = nil
        let resources = resources
        playbackTask = Task { @MainActor [weak self, resources] in
            let entry = await resources.audioEntry(for: text)
            guard !Task.isCancelled, let self else { return }
            self.playbackTask = nil
            guard let entry else {
                self.lastPlaybackError = "No local Japanese audio file is mapped for \(text)."
                self.finishPlayback()
                return
            }
            self.startPlayback(text, entry: entry)
        }
    }

    private func startPlayback(_ text: String, entry: JapaneseAudioManifest.Entry) {
        guard let url = JapaneseAudioLibrary.bundledAudioURL(fileName: entry.file, in: bundle) else {
            lastPlaybackError = "The local Japanese audio file \(entry.file) is missing."
            finishPlayback()
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)

            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = 1
            player.prepareToPlay()
            guard player.play() else {
                lastPlaybackError = "The local Japanese audio file could not start playing."
                finishPlayback()
                return
            }

            self.player = player
            activeText = text
            lastPlayedText = text
            lastPlaybackError = nil
            isPlayingAudio = true

            completionTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(player.duration + 0.08))
                guard !Task.isCancelled else { return }
                self?.finishPlayback()
            }
        } catch {
            lastPlaybackError = error.localizedDescription
            finishPlayback()
        }
    }

    func isPlaying(_ text: String) -> Bool {
        isPlayingAudio && activeText == text
    }

    func stop() {
        stop(deactivateSession: true)
    }

    private func stop(deactivateSession: Bool) {
        let playerToRetire = player
        playbackTask?.cancel()
        playbackTask = nil
        completionTask?.cancel()
        completionTask = nil
        player = nil
        if let playerToRetire {
            retire(playerToRetire)
        }
        activeText = nil
        isPlayingAudio = false
        if deactivateSession {
            scheduleSessionDeactivation()
        }
    }

    private func finishPlayback() {
        completionTask = nil
        player = nil
        activeText = nil
        isPlayingAudio = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func retire(_ player: AVAudioPlayer) {
        player.stop()
        retiringPlayers.append(player)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            self?.retiringPlayers.removeAll { $0 === player }
        }
    }

    private func scheduleSessionDeactivation() {
        deactivationTask?.cancel()
        deactivationTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            self?.deactivationTask = nil
        }
    }
}
