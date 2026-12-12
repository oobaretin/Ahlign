import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @EnvironmentObject private var networkMonitor: NetworkMonitor
    @StateObject private var viewModel = SessionViewModel()
    @State private var showSession = false
    @State private var showPaywall = false
    @State private var showOnboarding = OnboardingStore.shouldShow
    @State private var showSplash = !OnboardingStore.shouldShow
    @State private var homePulse = 0.65
    @State private var isEnteringJourney = false
    @State private var beginPressed = false

    private var metadataPlaceholder: Bool {
        subscriptions.isLoading
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                LinearGradient(
                    colors: [.purple.opacity(0.15), .black, .pink.opacity(0.08)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                mainContent
                    .opacity(showSplash ? 0 : 1)

                if showSplash {
                    LaunchSplashView()
                        .transition(.opacity)
                }
            }
            .preferredColorScheme(.dark)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                homeBottomBar
            }
            .fullScreenCover(isPresented: $showSession) {
                MeditationPlayerView(viewModel: viewModel)
            }
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView(isPresented: $showOnboarding, onComplete: {
                    if !subscriptions.hasPremiumAccess {
                        showPaywall = true
                    }
                })
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(subscriptions: subscriptions)
            }
            .onChange(of: subscriptions.hasPremiumAccess) { _, hasAccess in
                viewModel.hasPremiumAccess = hasAccess
            }
            .onChange(of: showSession) { _, isShowing in
                if !isShowing {
                    viewModel.stats = SessionStore.loadStats()
                }
            }
            .onAppear {
                viewModel.stats = SessionStore.loadStats()
                Task {
                    await subscriptions.refresh()
                    viewModel.hasPremiumAccess = subscriptions.hasPremiumAccess
                    viewModel.settings.hydrateCredentialFromSecureStores()
                }
                if showSplash {
                    Task {
                        try? await Task.sleep(for: .milliseconds(1400))
                        if let animation = A11y.animation(MotionTokens.Ease.feedback) {
                            withAnimation(animation) {
                                showSplash = false
                            }
                        } else {
                            showSplash = false
                        }
                    }
                }
                startHomeBreathing()
            }
        }
    }

    private var mainContent: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            headerRow
                .padding(.horizontal, DesignTokens.horizontalPadding)
                .padding(.top, DesignTokens.tightSpacing)

            habitStats
                .padding(.horizontal, DesignTokens.horizontalPadding)

            if !networkMonitor.isConnected {
                OfflineBanner()
                    .padding(.horizontal, DesignTokens.horizontalPadding)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Spacer(minLength: DesignTokens.stackSpacing)

            MeditationFigureView(
                activeStep: .root,
                lockedIDs: [],
                pulseScale: isEnteringJourney ? 1.06 : 1,
                pulseGlow: homePulse,
                showAllLocked: false,
                style: .homePreview
            )
            .frame(maxHeight: 400)
            .padding(.horizontal, DesignTokens.horizontalPadding)
            .scaleEffect(isEnteringJourney ? 1.02 : 1)
            .motionAnimation(MotionTokens.Ease.pulse, value: isEnteringJourney)
            .accessibilityHidden(metadataPlaceholder)

            sessionSummaryBlock
                .padding(.horizontal, DesignTokens.horizontalPadding)

            Spacer(minLength: DesignTokens.sectionSpacing)
        }
    }

    private var headerRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                Text("Ahlign")
                    .font(DesignTokens.Typography.screenTitle)
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                durationSubtitle
            }
            Spacer(minLength: DesignTokens.stackSpacing)
            NavigationLink {
                SetupView(viewModel: viewModel)
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.body.weight(.medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark)
                    .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Customize affirmations")
            .disabled(isEnteringJourney)
            .opacity(isEnteringJourney ? DesignTokens.secondaryFocusOpacity : 1)

            NavigationLink {
                SettingsView(viewModel: viewModel)
            } label: {
                Image(systemName: "gearshape")
                    .font(.body.weight(.medium))
                    .foregroundStyle(DesignTokens.secondaryTextOnDark)
                    .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Settings")
            .disabled(isEnteringJourney)
            .opacity(isEnteringJourney ? DesignTokens.secondaryFocusOpacity : 1)
        }
    }

    private var durationSubtitle: some View {
        Group {
            if metadataPlaceholder {
                Text("Root → Crown · ~15 min")
                    .redacted(reason: .placeholder)
            } else {
                Text("Root → Crown · ~\(viewModel.estimatedMinutes) min")
            }
        }
        .font(DesignTokens.Typography.subhead)
        .foregroundStyle(DesignTokens.secondaryTextOnDark)
    }

    @ViewBuilder
    private var habitStats: some View {
        if metadataPlaceholder {
            VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                Text("Streak · 0 days")
                Text("Last journey · —")
            }
            .font(DesignTokens.Typography.caption)
            .foregroundStyle(DesignTokens.secondaryTextOnDark)
            .redacted(reason: .placeholder)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if hasHabitStats {
            VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                if viewModel.stats.currentStreakDays > 0 {
                    Text(streakLine)
                        .font(DesignTokens.Typography.caption.weight(.semibold))
                        .foregroundStyle(DesignTokens.secondaryTextOnDark)
                }
                if let relative = viewModel.stats.lastJourneyRelativeLabel {
                    Text("Last journey · \(relative)")
                        .font(DesignTokens.Typography.caption)
                        .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.75))
                }
                if viewModel.stats.completedJourneys > 0 {
                    Text("\(viewModel.stats.completedJourneys) journeys completed")
                        .font(DesignTokens.Typography.caption)
                        .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    private var hasHabitStats: Bool {
        viewModel.stats.currentStreakDays > 0
            || viewModel.stats.lastJourneyDay != nil
            || viewModel.stats.completedJourneys > 0
    }

    private var streakLine: String {
        let days = viewModel.stats.currentStreakDays
        let unit = days == 1 ? "day" : "days"
        return "Streak · \(days) \(unit)"
    }

    private var sessionSummaryBlock: some View {
        Group {
            if metadataPlaceholder {
                Text("Affirmation preview loading")
                    .redacted(reason: .placeholder)
            } else {
                Text(sessionSummary)
            }
        }
        .font(DesignTokens.Typography.caption)
        .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .frame(maxWidth: .infinity)
    }

    private var homeBottomBar: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            Button {
                beginJourney()
            } label: {
                Text(beginButtonTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: DesignTokens.primaryButtonMinHeight)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.accentPurple)
            .scaleEffect(beginPressed ? 0.97 : 1)
            .animation(MotionTokens.Spring.snap, value: beginPressed)
            .disabled(isEnteringJourney)
            .accessibilityLabel("Begin chakra journey from root to crown")
            .accessibilityHint(subscriptions.hasPremiumAccess ? "Starts your meditation session" : "Opens subscription options")

            if !subscriptions.hasPremiumAccess, !metadataPlaceholder {
                Text("Premium includes ElevenLabs voice")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.5))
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

    private var beginButtonTitle: String {
        if isEnteringJourney { return "Starting…" }
        if metadataPlaceholder { return "Begin journey" }
        return "Begin journey"
    }

    private func beginJourney() {
        guard !isEnteringJourney else { return }

        beginPressed = true
        Task {
            try? await Task.sleep(for: .milliseconds(120))
            beginPressed = false
        }

        viewModel.hasPremiumAccess = subscriptions.hasPremiumAccess
        guard subscriptions.hasPremiumAccess else {
            HapticFeedback.light.play()
            showPaywall = true
            return
        }

        isEnteringJourney = true
        HapticFeedback.success.play()

        if let animation = A11y.animation(.easeInOut(duration: 0.9)) {
            withAnimation(animation) {
                homePulse = 1
            }
        } else {
            homePulse = 1
        }

        Task {
            try? await Task.sleep(for: .milliseconds(1300))
            viewModel.startSession()
            showSession = true
            isEnteringJourney = false
            startHomeBreathing()
        }
    }

    private var sessionSummary: String {
        let first = viewModel.configuration(for: .root).affirmation.english
        let last = viewModel.configuration(for: .crown).affirmation.english
        return "\(first) → … → \(last)"
    }

    private func startHomeBreathing() {
        guard let animation = A11y.breatheLoopAnimation(duration: MotionTokens.Duration.breatheLoop) else {
            homePulse = 0.6
            return
        }
        withAnimation(animation) {
            homePulse = 0.82
        }
    }
}