import SwiftUI

struct MeditationPlayerView: View {
    @ObservedObject var viewModel: SessionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEndConfirm = false
    @State private var preparePulse: CGFloat = 0.45
    @State private var pausePressed = false
    @State private var nextPressed = false

    private var config: ChakraConfiguration {
        viewModel.configuration(for: viewModel.currentStep)
    }

    /// Dim progress and secondary chrome while the active step pulses (principle 6).
    private var focusOnCenter: Bool {
        viewModel.isSessionActive
            && !viewModel.isPaused
            && !viewModel.isPreparing
            && viewModel.glowPhase == .pulsing
    }

    private var chromeFocusOpacity: Double {
        focusOnCenter ? DesignTokens.secondaryFocusOpacity : 1
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                stepTintGradient.ignoresSafeArea()

                if viewModel.showCompletion {
                    CompletionView(viewModel: viewModel)
                } else if viewModel.isPreparing {
                    preparingOverlay
                } else {
                    sessionContent
                }
            }
            .preferredColorScheme(.dark)
            .navigationBarHidden(true)
        }
    }

    private var stepTintGradient: some View {
        LinearGradient(
            colors: [viewModel.currentStep.color.opacity(0.1), .black, .black],
            startPoint: .top,
            endPoint: .bottom
        )
        .animation(A11y.animation(MotionTokens.Ease.standard) ?? .default, value: viewModel.currentStep)
    }

    private var preparingOverlay: some View {
        VStack(spacing: DesignTokens.sectionSpacing) {
            MeditationFigureView(
                activeStep: .root,
                lockedIDs: [],
                pulseScale: 1.08,
                pulseGlow: preparePulse,
                showAllLocked: false,
                style: .seated
            )
            .frame(maxHeight: 380)
            .padding(.horizontal, DesignTokens.horizontalPadding)
            .onAppear { startPrepareBreathing() }

            Text("Settle in…")
                .font(DesignTokens.Typography.subhead)
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func startPrepareBreathing() {
        guard let animation = A11y.breatheLoopAnimation(duration: MotionTokens.Duration.preparingLoop) else {
            preparePulse = 0.85
            return
        }
        withAnimation(animation) {
            preparePulse = 1
        }
    }

    private var sessionContent: some View {
        VStack(spacing: 0) {
            sessionTopBar
                .padding(.horizontal, DesignTokens.horizontalPadding)
                .padding(.top, DesignTokens.stackSpacing)
                .opacity(chromeFocusOpacity)
                .animation(MotionTokens.Ease.feedback, value: focusOnCenter)

            phaseLabel
                .padding(.top, DesignTokens.tightSpacing)
                .opacity(chromeFocusOpacity)
                .animation(MotionTokens.Ease.feedback, value: focusOnCenter)

            MeditationFigureView(
                activeStep: viewModel.currentStep,
                lockedIDs: viewModel.lockedChakraIDs,
                pulseScale: viewModel.pulseScale,
                pulseGlow: viewModel.pulseGlow,
                showAllLocked: false
            )
            .frame(maxHeight: 400)
            .padding(.horizontal, DesignTokens.horizontalPadding)
            .padding(.top, DesignTokens.tightSpacing)
            .contentShape(Rectangle())
            .onTapGesture {
                if viewModel.settings.tapToAdvance {
                    viewModel.advanceToNextRepetition()
                }
            }
            .accessibilityLabel("Meditation figure")
            .accessibilityHint(viewModel.settings.tapToAdvance ? "Tap to advance to the next repetition" : "")

            affirmationBlock
                .padding(.horizontal, DesignTokens.horizontalPadding)
                .padding(.top, DesignTokens.stackSpacing)

            if viewModel.isPaused {
                pausedBadge
                    .padding(.top, DesignTokens.stackSpacing)
            }

            Spacer(minLength: DesignTokens.tightSpacing)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            playerBottomChrome
        }
        .overlay(alignment: .top) {
            statusBannerOverlay
        }
        .alert("End session?", isPresented: $showEndConfirm) {
            Button("Keep going", role: .cancel) {}
            Button("End", role: .destructive) {
                viewModel.endSession()
                dismiss()
            }
        } message: {
            Text("Your progress in this journey will be lost.")
        }
    }

    private var sessionTopBar: some View {
        HStack(spacing: DesignTokens.stackSpacing) {
            progressDots
            Spacer(minLength: 0)
            RepetitionProgressRing(
                current: viewModel.currentRepetition,
                total: max(1, config.repetitionCount),
                color: viewModel.currentStep.color
            )
            Button {
                showEndConfirm = true
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(DesignTokens.secondaryTextOnDark)
                    .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                    .background(Color.white.opacity(0.06))
                    .clipShape(Circle())
            }
            .accessibilityLabel("End session")
        }
    }

    private var phaseLabel: some View {
        Text("\(viewModel.currentStep.rawValue) · \(viewModel.currentStep.headerPhrase)")
            .font(DesignTokens.Typography.sessionPhase)
            .foregroundStyle(viewModel.currentStep.color)
            .contentTransition(.numericText())
            .id(viewModel.currentStep)
    }

    private var affirmationBlock: some View {
        Text(config.affirmation.english)
            .font(DesignTokens.Typography.affirmation)
            .multilineTextAlignment(.center)
            .foregroundStyle(DesignTokens.primaryTextOnDark)
            .lineLimit(4)
            .minimumScaleFactor(0.92)
            .accessibilityAddTraits(.isHeader)
            .id(config.selectedAffirmationID)
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    private var pausedBadge: some View {
        Label("Paused", systemImage: "pause.circle.fill")
            .font(DesignTokens.Typography.caption.weight(.semibold))
            .foregroundStyle(DesignTokens.secondaryTextOnDark)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(DesignTokens.surfaceOnDark)
            .clipShape(Capsule())
            .accessibilityElement(children: .combine)
    }

    private var playerBottomChrome: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            HStack(spacing: DesignTokens.stackSpacing) {
                pauseResumeButton

                if viewModel.settings.tapToAdvance {
                    nextRepetitionButton
                }
            }

            if !viewModel.settings.tapToAdvance {
                Text("Enable tap-to-advance in Settings to skip ahead.")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.tertiaryTextOnDark)
            }
        }
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .padding(.top, DesignTokens.stackSpacing)
        .padding(.bottom, DesignTokens.sectionSpacing)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.35)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var pauseResumeButton: some View {
        Button {
            pausePressed = true
            viewModel.togglePause()
            Task {
                try? await Task.sleep(for: .milliseconds(120))
                pausePressed = false
            }
        } label: {
            Label(
                viewModel.isPaused ? "Resume" : "Pause",
                systemImage: viewModel.isPaused ? "play.fill" : "pause.fill"
            )
            .font(.headline)
            .frame(maxWidth: .infinity)
            .frame(minHeight: DesignTokens.primaryButtonMinHeight)
        }
        .buttonStyle(.borderedProminent)
        .tint(DesignTokens.accentPurple)
        .scaleEffect(pausePressed ? 0.97 : 1)
        .animation(MotionTokens.Spring.snap, value: pausePressed)
        .accessibilityLabel(viewModel.isPaused ? "Resume session" : "Pause session")
    }

    private var nextRepetitionButton: some View {
        Button {
            nextPressed = true
            viewModel.advanceToNextRepetition()
            Task {
                try? await Task.sleep(for: .milliseconds(120))
                nextPressed = false
            }
        } label: {
            Image(systemName: "forward.fill")
                .font(.headline)
                .frame(width: DesignTokens.primaryButtonMinHeight, height: DesignTokens.primaryButtonMinHeight)
        }
        .buttonStyle(.bordered)
        .tint(DesignTokens.secondaryTextOnDark)
        .scaleEffect(nextPressed ? 0.97 : 1)
        .animation(MotionTokens.Spring.snap, value: nextPressed)
        .accessibilityLabel("Next repetition")
    }

    @ViewBuilder
    private var statusBannerOverlay: some View {
        if let banner = viewModel.statusBanner, !viewModel.isPreparing {
            Text(banner)
                .font(DesignTokens.Typography.caption.weight(.medium))
                .foregroundStyle(DesignTokens.primaryTextOnDark)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .padding(.horizontal, DesignTokens.horizontalPadding)
                .padding(.top, 52)
                .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    private var progressDots: some View {
        HStack(spacing: DesignTokens.tightSpacing) {
            ForEach(ChakraStep.allCases) { step in
                Circle()
                    .fill(dotColor(for: step))
                    .frame(
                        width: step == viewModel.currentStep ? 9 : 7,
                        height: step == viewModel.currentStep ? 9 : 7
                    )
                    .animation(MotionTokens.Ease.feedback, value: viewModel.currentStep)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Journey progress, step \(viewModel.currentStep.rawValue) of 7")
    }

    private func dotColor(for step: ChakraStep) -> Color {
        if viewModel.lockedChakraIDs.contains(step.rawValue) {
            return step.color
        }
        if step == viewModel.currentStep {
            return .white
        }
        return .white.opacity(0.25)
    }
}

// MARK: - Completion

struct CompletionView: View {
    @ObservedObject var viewModel: SessionViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var donePressed = false
    @State private var againPressed = false
    @State private var revealAmount: CGFloat = 0.05
    @State private var titleOpacity: Double = 0
    @State private var detailsOpacity: Double = 0
    @State private var celebrationGlow: CGFloat = 0.72
    @State private var celebrationLitSteps: Set<Int> = []
    @State private var celebrationActiveStep: ChakraStep = .root
    @State private var didRunEntrance = false

    var body: some View {
        ZStack {
            completionBackground

            VStack(spacing: DesignTokens.tightSpacing) {
                titleBlock
                    .opacity(titleOpacity)
                    .padding(.top, DesignTokens.stackSpacing)
                    .padding(.bottom, DesignTokens.tightSpacing)

                figureRevealBlock
                    .padding(.horizontal, DesignTokens.horizontalPadding)
                    .frame(maxHeight: .infinity)

                completionSummaryCard
                    .opacity(detailsOpacity)
                    .padding(.horizontal, DesignTokens.horizontalPadding)
                    .padding(.bottom, DesignTokens.tightSpacing)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: DesignTokens.stackSpacing) {
            completionBottomBar
                .opacity(detailsOpacity)
        }
        .onAppear {
            guard !didRunEntrance else { return }
            didRunEntrance = true
            viewModel.stats = SessionStore.loadStats()
            runEntranceSequence()
        }
        .accessibilityElement(children: .contain)
    }

    private var completionBackground: some View {
        ZStack {
            LinearGradient(
                colors: ChakraStep.allCases.map { $0.color.opacity(0.12) } + [Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [
                    ChakraStep.heart.color.opacity(0.14),
                    ChakraStep.crown.color.opacity(0.08),
                    .clear,
                ],
                center: UnitPoint(x: 0.5, y: 0.42),
                startRadius: 24,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }

    private var titleBlock: some View {
        Text("Aligned")
            .font(DesignTokens.Typography.screenTitle)
            .foregroundStyle(
                LinearGradient(colors: ChakraStep.allCases.map(\.color), startPoint: .leading, endPoint: .trailing)
            )
            .accessibilityAddTraits(.isHeader)
    }

    private var figureRevealBlock: some View {
        MeditationFigureView(
            activeStep: celebrationActiveStep,
            lockedIDs: celebrationPendingLockedIDs,
            pulseScale: 1,
            pulseGlow: celebrationGlow,
            showAllLocked: false,
            celebrationLitSteps: celebrationLitSteps
        )
        .frame(maxWidth: .infinity, maxHeight: 440)
        .mask {
            GeometryReader { geo in
                let side = max(geo.size.width, geo.size.height) * 1.05
                Circle()
                    .frame(width: side * revealAmount, height: side * revealAmount)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
        .accessibilityLabel(completionFigureAccessibilityLabel)
    }

    private var celebrationPendingLockedIDs: Set<Int> {
        Set(
            ChakraStep.allCases
                .map(\.rawValue)
                .filter { id in
                    !celebrationLitSteps.contains(id) && id != celebrationActiveStep.rawValue
                }
        )
    }

    private var completionFigureAccessibilityLabel: String {
        if celebrationLitSteps.count == ChakraStep.allCases.count {
            return "All centers illuminated"
        }
        return "Lighting centers from root to crown, \(celebrationLitSteps.count) of \(ChakraStep.allCases.count) complete"
    }

    private var completionSummaryCard: some View {
        VStack(spacing: DesignTokens.tightSpacing) {
            Text("You are aligned.")
                .font(DesignTokens.Typography.affirmation)
                .foregroundStyle(DesignTokens.primaryTextOnDark)

            if let streakLine = completionStreakLine {
                Text(streakLine)
                    .font(DesignTokens.Typography.caption.weight(.semibold))
                    .foregroundStyle(DesignTokens.secondaryTextOnDark)
            }

            Text(journeyStatsLine)
                .font(DesignTokens.Typography.caption)
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.stackSpacing)
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .background {
            RoundedRectangle(cornerRadius: DesignTokens.cardCornerRadius, style: .continuous)
                .fill(DesignTokens.surfaceOnDark)
                .overlay {
                    RoundedRectangle(cornerRadius: DesignTokens.cardCornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.06), lineWidth: 1)
                }
        }
        .accessibilityElement(children: .combine)
    }

    private var completionStreakLine: String? {
        let days = viewModel.stats.currentStreakDays
        guard days > 0 else { return nil }
        let unit = days == 1 ? "day" : "days"
        return "Streak · \(days) \(unit)"
    }

    private var journeyStatsLine: String {
        let count = viewModel.stats.completedJourneys
        let duration = viewModel.estimatedMinutes
        let journeyWord = count == 1 ? "journey" : "journeys"
        return "About \(duration) min · \(count) \(journeyWord) completed"
    }

    private var completionBottomBar: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            Button {
                againPressed = true
                HapticFeedback.light.play()
                Task {
                    try? await Task.sleep(for: .milliseconds(100))
                    againPressed = false
                }
                viewModel.restartSameSession()
                resetCelebrationAnimation()
            } label: {
                Text("Journey again")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: DesignTokens.minTouchTarget)
            }
            .buttonStyle(.bordered)
            .tint(DesignTokens.secondaryTextOnDark)
            .scaleEffect(againPressed ? 0.97 : 1)
            .animation(MotionTokens.Spring.snap, value: againPressed)
            .accessibilityLabel("Start the same journey again")

            Button {
                donePressed = true
                HapticFeedback.success.play()
                viewModel.endSession()
                Task {
                    try? await Task.sleep(for: .milliseconds(Int(MotionTokens.Duration.feedback * 1000)))
                    dismiss()
                }
            } label: {
                Text("Done")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: DesignTokens.primaryButtonMinHeight)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.accentPurple)
            .scaleEffect(donePressed ? 0.97 : 1)
            .animation(MotionTokens.Spring.snap, value: donePressed)
            .accessibilityLabel("Finish and return home")
        }
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .padding(.top, DesignTokens.stackSpacing)
        .padding(.bottom, DesignTokens.sectionSpacing)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.35)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func resetCelebrationAnimation() {
        didRunEntrance = false
        revealAmount = 0.05
        titleOpacity = 0
        detailsOpacity = 0
        celebrationGlow = 0.72
        celebrationLitSteps = []
        celebrationActiveStep = .root
    }

    private func runEntranceSequence() {
        if A11y.prefersReducedMotion {
            revealAmount = 1
            titleOpacity = 1
            detailsOpacity = 1
            celebrationGlow = 1
            celebrationLitSteps = Set(ChakraStep.allCases.map(\.rawValue))
            celebrationActiveStep = .crown
            HapticFeedback.success.play()
            return
        }

        if let titleAnim = A11y.animation(MotionTokens.Ease.feedback) {
            withAnimation(titleAnim) {
                titleOpacity = 1
            }
        } else {
            titleOpacity = 1
        }

        if let revealAnim = A11y.animation(.easeInOut(duration: MotionTokens.Duration.emphasis)) {
            withAnimation(revealAnim) {
                revealAmount = 1
            }
        } else {
            revealAmount = 1
        }

        Task {
            try? await Task.sleep(for: .milliseconds(320))
            await runChakraLightingSequence()
            if let glowAnim = A11y.breatheLoopAnimation(duration: MotionTokens.Duration.breatheLoop) {
                withAnimation(glowAnim) {
                    celebrationGlow = 0.95
                }
            } else {
                celebrationGlow = 1
            }
            if let detailsAnim = A11y.animation(MotionTokens.Ease.standard) {
                withAnimation(detailsAnim) {
                    detailsOpacity = 1
                }
            } else {
                detailsOpacity = 1
            }
        }
    }

    private func runChakraLightingSequence() async {
        let stepIntervalMs = 380
        for step in ChakraStep.allCases {
            if let pulseAnim = A11y.animation(MotionTokens.Ease.feedback) {
                withAnimation(pulseAnim) {
                    celebrationActiveStep = step
                }
            } else {
                celebrationActiveStep = step
            }
            try? await Task.sleep(for: .milliseconds(stepIntervalMs))

            if let settleAnim = A11y.animation(MotionTokens.Ease.standard) {
                withAnimation(settleAnim) {
                    celebrationLitSteps.insert(step.rawValue)
                }
            } else {
                celebrationLitSteps.insert(step.rawValue)
            }

            if step == .crown {
                HapticFeedback.success.play()
            }
        }

        celebrationActiveStep = .crown
    }
}