import SwiftUI

@MainActor
final class SessionViewModel: ObservableObject {
    @Published var configurations: [ChakraConfiguration]
    @Published var settings: AppSettings
    @Published var stats: SessionStats
    @Published var currentStep: ChakraStep = .root
    @Published var completedSteps: Set<ChakraStep> = []
    @Published var currentRepetition: Int = 0
    @Published var glowPhase: ChakraGlowPhase = .idle
    @Published var pulseScale: CGFloat = 1.0
    @Published var pulseGlow: CGFloat = 0.5
    @Published var isSessionActive = false
    @Published var showCompletion = false
    @Published var lockedChakraIDs: Set<Int> = []
    @Published var statusBanner: String?
    @Published var isPreparing = false
    @Published var isPaused = false
    @Published var hasPremiumAccess = false

    let audioPlayer = AffirmationAudioPlayer()
    private var pulseTask: Task<Void, Never>?
    private var sessionTask: Task<Void, Never>?

    init() {
        configurations = SessionStore.loadConfigurations()
        settings = SessionStore.loadSettings()
        stats = SessionStore.loadStats()
    }

    var estimatedMinutes: Int {
        configurations.estimatedDurationMinutes(
            voiceEnabled: settings.voiceEnabled,
            intervalSeconds: settings.affirmationIntervalSeconds
        )
    }

    func saveSetup() {
        SessionStore.saveConfigurations(configurations)
        SessionStore.saveSettings(settings)
    }

    func applyDefaultRepetitionsToAll() {
        let value = settings.defaultRepetitionsPerChakra
        for i in configurations.indices {
            configurations[i].repetitionCount = value
        }
        saveSetup()
    }

    func resetConfigurationsToDefaults() {
        configurations = ChakraConfiguration.defaultConfigurations()
        saveSetup()
    }

    func configuration(for step: ChakraStep) -> ChakraConfiguration {
        configurations.first { $0.step == step }!
    }

    /// Single source of truth for journey step UI (dots, phase label, progress ring).
    var journeyStepIndex: Int { currentStep.rawValue }

    static let journeyStepCount: Int = ChakraStep.allCases.count

    func startSession() {
        settings.hydrateCredentialFromSecureStores()
        if settings.voiceEnabled, settings.elevenLabsAPIKey.isEmpty {
            #if DEBUG
            statusBanner = "No API key in this build — Clean Build after saving Secrets.xcconfig"
            #else
            statusBanner = "Voice is unavailable in this build."
            #endif
        }
        saveSetup()
        cancelSessionWork()
        currentStep = .root
        completedSteps = []
        lockedChakraIDs = []
        currentRepetition = 0
        glowPhase = .idle
        showCompletion = false
        isSessionActive = true
        isPaused = false
        isPreparing = true
        statusBanner = nil

        sessionTask = Task {
            try? await Task.sleep(for: .milliseconds(850))
            guard isSessionActive else { return }
            isPreparing = false
            glowPhase = .pulsing
            await runRepetitionCycle()
        }
    }

    func togglePause() {
        guard isSessionActive, !showCompletion, !isPreparing else { return }
        isPaused.toggle()
        if isPaused {
            audioPlayer.stop()
            pulseTask?.cancel()
            statusBanner = "Paused"
        } else {
            statusBanner = nil
            HapticFeedback.light.play()
        }
    }

    func advanceToNextRepetition() {
        guard isSessionActive, !showCompletion, !isPreparing else { return }
        audioPlayer.stop()
        pulseTask?.cancel()
        HapticFeedback.light.play()
        skipCurrentRepetition = true
    }

    private var skipCurrentRepetition = false

    func endSession() {
        cancelSessionWork()
        audioPlayer.stop()
        isSessionActive = false
        showCompletion = false
        isPreparing = false
        isPaused = false
        glowPhase = .idle
        statusBanner = nil
    }

    private func cancelSessionWork() {
        sessionTask?.cancel()
        pulseTask?.cancel()
        sessionTask = nil
    }

    private func waitWhilePaused() async {
        while isPaused, isSessionActive {
            try? await Task.sleep(for: .milliseconds(200))
        }
    }

    private func affirmationGap() async {
        let seconds = settings.affirmationIntervalSeconds
        guard seconds > 0 else { return }
        let steps = Int(seconds / 0.2)
        for _ in 0 ..< steps {
            await waitWhilePaused()
            guard isSessionActive, !skipCurrentRepetition else { return }
            try? await Task.sleep(for: .milliseconds(200))
        }
    }

    private func runRepetitionCycle() async {
        guard isSessionActive, !showCompletion else { return }

        let config = configuration(for: currentStep)
        let total = max(1, config.repetitionCount)
        glowPhase = .pulsing

        for rep in 1 ... total {
            await waitWhilePaused()
            guard isSessionActive, currentStep == config.step else { return }

            skipCurrentRepetition = false
            currentRepetition = rep

            await triggerPulse()

            if skipCurrentRepetition { continue }

            let result = await audioPlayer.speak(
                text: config.affirmation.english,
                settings: settings,
                hasPremiumAccess: hasPremiumAccess
            )
            showSpeakStatus(result)

            if skipCurrentRepetition { continue }

            await affirmationGap()
            if skipCurrentRepetition { continue }
        }

        guard isSessionActive else { return }
        await lockCurrentChakra()
    }

    private func showSpeakStatus(_ result: AffirmationAudioPlayer.SpeakResult) {
        switch result {
        case .success:
            break
        case .silentTiming:
            if !settings.voiceEnabled {
                statusBanner = "Silent mode"
            }
        case .voiceUnavailable(let reason):
            switch reason {
            case .premiumRequired:
                statusBanner = "Premium required for ElevenLabs voice"
            case .missingAPIKey:
                #if DEBUG
                statusBanner = "ElevenLabs key missing — Clean Build after Secrets.xcconfig"
                #else
                statusBanner = "Voice is unavailable. Check your connection or try again later."
                #endif
            case .elevenLabsFailed:
                statusBanner = "Voice playback failed — rebuild app or check network"
            }
            Task {
                try? await Task.sleep(for: .seconds(3.5))
                statusBanner = nil
            }
        }
    }

    private func triggerPulse() async {
        if A11y.prefersReducedMotion {
            withAnimation(MotionTokens.Ease.feedback) {
                pulseGlow = 1.0
                pulseScale = 1.0
            }
            return
        }

        HapticFeedback.soft.play()
        pulseTask?.cancel()
        let pulseIn = MotionTokens.Duration.pulseIn
        let pulseHold = MotionTokens.Duration.pulseHold
        let pulseOut = MotionTokens.Duration.pulseOut
        pulseTask = Task {
            withAnimation(.easeInOut(duration: pulseIn)) {
                pulseScale = 1.12
                pulseGlow = 1.0
            }
            try? await Task.sleep(for: .milliseconds(Int(pulseIn * 1000)))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: pulseHold)) {
                pulseScale = 0.94
                pulseGlow = 0.55
            }
            try? await Task.sleep(for: .milliseconds(Int(pulseHold * 1000)))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: pulseOut)) {
                pulseScale = 1.0
                pulseGlow = 0.75
            }
        }
    }

    private func lockCurrentChakra() async {
        glowPhase = .locked
        lockedChakraIDs.insert(currentStep.rawValue)
        completedSteps.insert(currentStep)
        pulseScale = 1.0
        pulseGlow = 1.0
        HapticFeedback.success.play()

        glowPhase = .transitioning
        try? await Task.sleep(for: .milliseconds(900))
        guard isSessionActive else { return }

        if let next = currentStep.next {
            withAnimation(.easeInOut(duration: 0.35)) {
                currentStep = next
            }
            currentRepetition = 0
            glowPhase = .pulsing
            await runRepetitionCycle()
        } else {
            glowPhase = .locked
            showCompletion = true
            SessionStore.recordJourneyCompleted()
            stats = SessionStore.loadStats()
        }
    }

    func restartSameSession() {
        showCompletion = false
        startSession()
    }
}