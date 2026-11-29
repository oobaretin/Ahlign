import AVFoundation
import Combine

@MainActor
final class AffirmationAudioPlayer: ObservableObject {
    enum SpeakResult {
        case success
        case silentTiming
        case voiceUnavailable(VoiceUnavailableReason)
    }

    enum VoiceUnavailableReason {
        case premiumRequired
        case missingAPIKey
        case elevenLabsFailed
    }

    @Published private(set) var isSpeaking = false

    private var player: AVAudioPlayer?
    private var avPlayer: AVPlayer?
    private var audioEngine: AVAudioEngine?
    private var engineNode: AVAudioPlayerNode?
    private let elevenLabs = ElevenLabsService()

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true, options: [])
    }

    func speak(text: String, settings: AppSettings, hasPremiumAccess: Bool) async -> SpeakResult {
        configureAudioSession()
        isSpeaking = true
        defer { isSpeaking = false }

        guard settings.voiceEnabled else {
            return .silentTiming
        }

        guard hasPremiumAccess else {
            return .voiceUnavailable(.premiumRequired)
        }

        let resolvedKey: String = {
            if VoiceSecrets.isPlausibleAPIKey(settings.elevenLabsAPIKey) {
                return settings.elevenLabsAPIKey
            }
            return VoiceSecrets.elevenLabsAPIKey
        }()
        guard VoiceSecrets.isPlausibleAPIKey(resolvedKey) else {
            return .voiceUnavailable(.missingAPIKey)
        }

        do {
            var elevenSettings = settings
            elevenSettings.useElevenLabs = true
            elevenSettings.elevenLabsAPIKey = resolvedKey
            let vid = elevenSettings.elevenLabsVoiceID
            if vid.isEmpty || vid.count > 64 || !vid.allSatisfy({ $0.isLetter || $0.isNumber }) {
                elevenSettings.elevenLabsVoiceID = VoiceSecrets.elevenLabsVoiceID
            }
            let url = try await elevenLabs.synthesize(text: text, settings: elevenSettings)
            try await playFile(url: url)
            return .success
        } catch {
            return .voiceUnavailable(.elevenLabsFailed)
        }
    }

    private func playbackCopyURL(for source: URL) throws -> URL {
        let dest = FileManager.default.temporaryDirectory
            .appendingPathComponent("ahlign-play-\(UUID().uuidString).mp3")
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: source, to: dest)
        return dest
    }

    private func playFile(url: URL) async throws {
        configureAudioSession()
        let playURL = try playbackCopyURL(for: url)
        defer { try? FileManager.default.removeItem(at: playURL) }

        let bytes = (try? FileManager.default.attributesOfItem(atPath: playURL.path)[.size] as? Int) ?? 0
        guard bytes > 256 else { throw PlaybackError.emptyAudioFile }

        let asset = AVURLAsset(url: playURL)
        let loadedDuration = try await asset.load(.duration)
        let durationSec = CMTimeGetSeconds(loadedDuration)
        guard durationSec.isFinite, durationSec >= 0.05 else {
            throw PlaybackError.playerStartFailed
        }

        teardownPlayback()

        var started = false

        if let engineResult = try? playWithAudioEngine(url: playURL), engineResult.running {
            started = true
        }

        if !started, let audioPlayer = try? AVAudioPlayer(contentsOf: playURL) {
            audioPlayer.volume = 1.0
            audioPlayer.prepareToPlay()
            player = audioPlayer
            let playReturned = audioPlayer.play()
            try? await Task.sleep(for: .milliseconds(80))
            if playReturned || audioPlayer.isPlaying {
                started = true
            }
        }

        if !started {
            let item = AVPlayerItem(asset: asset)
            _ = await waitForPlayableItem(item, timeoutSec: 0.75)
            let streamPlayer = AVPlayer(playerItem: item)
            avPlayer = streamPlayer
            streamPlayer.volume = 1.0
            streamPlayer.automaticallyWaitsToMinimizeStalling = false
            streamPlayer.play()
            try? await Task.sleep(for: .milliseconds(200))
            if streamPlayer.rate > 0.01 || streamPlayer.timeControlStatus == .playing {
                started = true
            }
        }

        guard started else {
            throw PlaybackError.playerStartFailed
        }

        try await Task.sleep(for: .seconds(durationSec + 0.2))
    }

    private struct EnginePlayback {
        let running: Bool
        let durationSec: Double
    }

    private func playWithAudioEngine(url: URL) throws -> EnginePlayback {
        let file = try AVAudioFile(forReading: url)
        let sampleRate = file.processingFormat.sampleRate
        let durationSec = sampleRate > 0 ? Double(file.length) / sampleRate : 0
        guard durationSec >= 0.05 else { return EnginePlayback(running: false, durationSec: 0) }

        let engine = AVAudioEngine()
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: file.processingFormat)
        try engine.start()
        node.scheduleFile(file, at: nil)
        node.play()
        audioEngine = engine
        engineNode = node
        return EnginePlayback(running: engine.isRunning, durationSec: durationSec)
    }

    private func teardownPlayback() {
        engineNode?.stop()
        audioEngine?.stop()
        engineNode = nil
        audioEngine = nil
        player?.stop()
        player = nil
        avPlayer?.pause()
        avPlayer?.replaceCurrentItem(with: nil)
        avPlayer = nil
    }

    private func waitForPlayableItem(_ item: AVPlayerItem, timeoutSec: TimeInterval) async -> Bool {
        if item.status == .readyToPlay { return true }
        let deadline = Date().addingTimeInterval(timeoutSec)
        while item.status == .unknown, Date() < deadline {
            try? await Task.sleep(for: .milliseconds(50))
        }
        return item.status == .readyToPlay
    }

    private enum PlaybackError: Error {
        case playerStartFailed
        case emptyAudioFile
    }

    func stop() {
        teardownPlayback()
        isSpeaking = false
    }
}