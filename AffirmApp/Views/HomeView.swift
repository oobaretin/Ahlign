import SwiftUI

struct HomeView: View {
    @Namespace private var journeyFigureNamespace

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
    @State private var homeJourneyDetent: HomeJourneyDetent = .peek

    private var metadataPlaceholder: Bool {
        subscriptions.isLoading
    }

    private var showJourneyPanel: Bool {
        !showSplash && !showSession && !showOnboarding && !showPaywall
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                ZStack {
                    LinearGradient(
                        colors: [.purple.opacity(0.15), .black, .pink.opacity(0.08)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    RadialGradient(
                        colors: [
                            ChakraStep.root.color.opacity(0.1),
                            .purple.opacity(0.06),
                            .clear,
                        ],
                        center: UnitPoint(x: 0.5, y: 0.44),
                        startRadius: 20,
                        endRadius: 380
                    )
                }
                .ignoresSafeArea()

                mainContent
                    .opacity(showSplash ? 0 : 1)

                if showSplash {
                    LaunchSplashView()
                        .transition(.opacity)
                }

                if showSession {
                    MeditationPlayerView(
                        viewModel: viewModel,
                        isPresented: $showSession,
                        figureNamespace: journeyFigureNamespace
                    )
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
            .preferredColorScheme(.dark)
            .safeAreaInset(edge: .bottom, spacing: DesignTokens.tightSpacing) {
                if showJourneyPanel {
                    homeBottomStack
                }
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
                if !isShowing {
                    homeJourneyDetent = .peek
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
        GeometryReader { geo in
            let figureHeight = DesignTokens.JourneyLayout.resolvedFigureHeight(
                availableHeight: geo.size.height,
                reservedBottom: estimatedHomeBottomReserve
            )
            VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                headerRow
                    .padding(.horizontal, DesignTokens.horizontalPadding)
                    .padding(.top, DesignTokens.tightSpacing)
                    .opacity(isEnteringJourney ? DesignTokens.secondaryFocusOpacity : 1)
                    .motionAnimation(MotionTokens.Ease.feedback, value: isEnteringJourney)

                if !networkMonitor.isConnected {
                    OfflineBanner()
                        .padding(.horizontal, DesignTokens.horizontalPadding)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if !showSession {
                    homeFigureBlock(layoutHeight: figureHeight)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                } else {
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    /// Approximate bottom inset (drawer peek + caption + button) for SE figure sizing.
    private var estimatedHomeBottomReserve: CGFloat { 228 }

    private func homeFigureBlock(layoutHeight: CGFloat) -> some View {
        JourneyChakraFigure(namespace: journeyFigureNamespace, layoutHeight: layoutHeight) {
            MeditationFigureView(
                activeStep: .root,
                lockedIDs: [],
                pulseScale: isEnteringJourney ? 1.06 : 1,
                pulseGlow: homePulse,
                showAllLocked: false,
                style: .homePreview
            )
            .scaleEffect(isEnteringJourney ? 1.02 : 1)
            .motionAnimation(MotionTokens.Ease.pulse, value: isEnteringJourney)
            .accessibilityHidden(metadataPlaceholder)
            .accessibilityLabel("Chakra journey preview from root to crown")
        }
    }

    private var headerRow: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                Text("Ahlign")
                    .font(DesignTokens.Typography.screenTitle)
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                homeHeaderStreakLine
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            homeToolbarMenu
        }
    }

    private var homeToolbarMenu: some View {
        Menu {
            NavigationLink {
                SetupView(viewModel: viewModel)
            } label: {
                Label("Customize affirmations", systemImage: "slider.horizontal.3")
            }

            NavigationLink {
                SettingsView(viewModel: viewModel)
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.title3.weight(.medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
                .frame(minWidth: DesignTokens.minTouchTarget, minHeight: DesignTokens.minTouchTarget)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("More options")
        .accessibilityHint("Customize affirmations or open settings")
        .disabled(isEnteringJourney)
        .opacity(isEnteringJourney ? DesignTokens.secondaryFocusOpacity : 1)
    }

    @ViewBuilder
    private var homeHeaderStreakLine: some View {
        if metadataPlaceholder {
            Text("Streak · 0 days")
                .font(DesignTokens.Typography.caption.weight(.semibold))
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
                .redacted(reason: .placeholder)
        } else if viewModel.stats.currentStreakDays > 0 {
            Text(streakLine)
                .font(DesignTokens.Typography.caption.weight(.semibold))
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
                .accessibilityLabel("Current streak, \(viewModel.stats.currentStreakDays) days")
        }
    }

    private var streakLine: String {
        let days = viewModel.stats.currentStreakDays
        let unit = days == 1 ? "day" : "days"
        return "Streak · \(days) \(unit)"
    }

    private var homeBottomStack: some View {
        VStack(alignment: .leading, spacing: DesignTokens.stackSpacing) {
            HomeJourneyDetailsDrawer(
                detent: $homeJourneyDetent,
                viewModel: viewModel,
                metadataPlaceholder: metadataPlaceholder
            )
            .opacity(isEnteringJourney ? DesignTokens.secondaryFocusOpacity : 1)
            .motionAnimation(MotionTokens.Ease.feedback, value: isEnteringJourney)

            homePrimaryActions
        }
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .padding(.top, DesignTokens.stackSpacing)
        .padding(.bottom, DesignTokens.sectionSpacing)
        .background {
            BottomChromeScrim()
        }
    }

    /// Duration caption sits directly above **Begin journey**.
    private var homePrimaryActions: some View {
        VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
            durationCaption
                .opacity(isEnteringJourney ? DesignTokens.secondaryFocusOpacity : 1)
                .motionAnimation(MotionTokens.Ease.feedback, value: isEnteringJourney)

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
        }
    }

    private var durationCaption: some View {
        Group {
            if metadataPlaceholder {
                Text("Root → Crown · ~15 min")
                    .redacted(reason: .placeholder)
            } else {
                Text("Root → Crown · ~\(viewModel.estimatedMinutes) min")
            }
        }
        .font(DesignTokens.Typography.caption)
        .foregroundStyle(DesignTokens.secondaryTextOnDark)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var beginButtonTitle: String {
        if isEnteringJourney { return "Starting…" }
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
            if let transition = A11y.animation(MotionTokens.Ease.standard) {
                withAnimation(transition) {
                    showSession = true
                }
            } else {
                showSession = true
            }
            isEnteringJourney = false
            startHomeBreathing()
        }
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