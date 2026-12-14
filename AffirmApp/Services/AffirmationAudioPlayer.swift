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

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true, options: [])
    }

    func speak(text: String, settings: AppSettings, hasPremiumAccess: Bool) async -> SpeakResult {
        try? configureAudioSession()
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
            .appendingPathComponent("halignd-play-\(UUID().uuidString).mp3")
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: source, to: dest)
        return dest
    }

    private func playFile(url: URL) async throws {
        try configureAudioSession()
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

        if let audioPlayer = try? AVAudioPlayer(contentsOf: playURL) {
            audioPlayer.volume = 1.0
            audioPlayer.prepareToPlay()
            player = audioPlayer
            let playReturned = audioPlayer.play()
            try? await Task.sleep(for: .milliseconds(80))
            if playReturned || audioPlayer.isPlaying {
                started = true
            } else {
                player = nil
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
            } else {
                avPlayer?.replaceCurrentItem(with: nil)
                avPlayer = nil
            }
        }

        if !started, let engineResult = await playWithAudioEngine(url: playURL), engineResult.running {
            started = true
        }

        guard started else {
            throw PlaybackError.playerStartFailed
        }

        try await waitForPlaybackCompletion(durationSec: durationSec)
    }

    /// Honors `stop()` without tearing down the engine mid–IO cycle from nested callbacks.
    private func waitForPlaybackCompletion(durationSec: Double) async throws {
        let end = Date().addingTimeInterval(durationSec + 0.2)
        while Date() < end {
            if !isSpeaking, player == nil, avPlayer == nil, audioEngine == nil {
                return
            }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private struct EnginePlayback {
        let running: Bool
        let durationSec: Double
    }

    private func playWithAudioEngine(url: URL) async -> EnginePlayback? {
        let file: AVAudioFile
        do {
            file = try AVAudioFile(forReading: url)
        } catch {
            return nil
        }

        let sampleRate = file.processingFormat.sampleRate
        let durationSec = sampleRate > 0 ? Double(file.length) / sampleRate : 0
        guard durationSec >= 0.05 else { return nil }

        let engine = AVAudioEngine()
        let node = AVAudioPlayerNode()
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: file.processingFormat)

        await node.scheduleFile(file, at: nil)

        do {
            try engine.start()
        } catch {
            return nil
        }

        let ready = await waitForEngineRenderCycle(node: node, engine: engine)
        guard ready else {
            if engine.isRunning {
                engine.stop()
            }
            engine.reset()
            return nil
        }

        node.play()
        audioEngine = engine
        engineNode = node
        return EnginePlayback(running: engine.isRunning, durationSec: durationSec)
    }

    /// `AVAudioPlayerNode.play()` before the first IO cycle causes `player did not see an IO cycle`.
    private func waitForEngineRenderCycle(node: AVAudioPlayerNode, engine: AVAudioEngine) async -> Bool {
        for _ in 0 ..< 12 {
            guard engine.isRunning else { return false }
            if let time = node.lastRenderTime, time.isSampleTimeValid {
                return true
            }
            try? await Task.sleep(for: .milliseconds(25))
        }
        return engine.isRunning
    }

    private func teardownPlayback() {
        if let node = engineNode, let engine = audioEngine {
            if node.isPlaying {
                node.stop()
            }
            if engine.isRunning {
                engine.stop()
            }
            engine.reset()
        }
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
        isSpeaking = false
        teardownPlayback()
    }
}