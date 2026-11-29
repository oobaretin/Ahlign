import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    var onComplete: () -> Void

    private struct Page: Identifiable {
        let id: Int
        let title: String
        let body: String
        let icon: String
        let showFigure: Bool
    }

    private let pages: [Page] = [
        Page(
            id: 0,
            title: "Listen",
            body: "With Premium, a calm voice guides each affirmation from Root to Crown.",
            icon: "waveform",
            showFigure: false
        ),
        Page(
            id: 1,
            title: "Glow",
            body: "Each center pulses with every repetition, then holds steady as you rise. Animations soften when Reduce Motion is on.",
            icon: "sparkles",
            showFigure: true
        ),
        Page(
            id: 2,
            title: "Ready",
            body: "Defaults are set. Tap the sliders on Home anytime to customize affirmations.",
            icon: "slider.horizontal.3",
            showFigure: false
        ),
    ]

    @State private var page = 0
    @State private var figurePulse = 0.55
    @State private var continuePressed = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            LinearGradient(
                colors: [DesignTokens.accentPurple.opacity(0.18), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                skipControl
                    .padding(.horizontal, DesignTokens.horizontalPadding)
                    .padding(.top, DesignTokens.stackSpacing)

                Spacer(minLength: DesignTokens.tightSpacing)

                pageVisual
                    .padding(.horizontal, DesignTokens.horizontalPadding)
                    .id(page)

                Text(pages[page].title)
                    .font(DesignTokens.Typography.screenTitle)
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                    .padding(.top, DesignTokens.sectionSpacing)
                    .contentTransition(.numericText())

                Text(pages[page].body)
                    .font(DesignTokens.Typography.subhead)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark)
                    .padding(.horizontal, DesignTokens.sectionSpacing)
                    .padding(.top, DesignTokens.stackSpacing)
                    .fixedSize(horizontal: false, vertical: true)

                pageIndicator
                    .padding(.top, DesignTokens.sectionSpacing)

                Spacer(minLength: DesignTokens.sectionSpacing)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                onboardingBottomBar
            }
        }
        .preferredColorScheme(.dark)
        .animation(A11y.animation(MotionTokens.Ease.standard) ?? .default, value: page)
    }

    private var skipControl: some View {
        HStack {
            Spacer()
            Button("Skip") {
                finishOnboarding()
            }
            .font(DesignTokens.Typography.subhead.weight(.medium))
            .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.6))
            .frame(minHeight: DesignTokens.minTouchTarget)
            .accessibilityHint("Mark onboarding complete and continue to the app")
        }
    }

    @ViewBuilder
    private var pageVisual: some View {
        if pages[page].showFigure {
            MeditationFigureView(
                activeStep: .root,
                lockedIDs: [],
                pulseScale: 1,
                pulseGlow: figurePulse,
                showAllLocked: false,
                style: .homePreview
            )
            .frame(height: 260)
            .onAppear { startFigureBreathing() }
            .onDisappear { figurePulse = 0.55 }
        } else {
            Image(systemName: pages[page].icon)
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(DesignTokens.accentPurple)
                .symbolEffect(.pulse, options: .repeating)
                .frame(height: 120)
                .accessibilityHidden(true)
        }
    }

    private var pageIndicator: some View {
        HStack(spacing: DesignTokens.tightSpacing) {
            ForEach(pages) { item in
                Circle()
                    .fill(item.id == page ? DesignTokens.primaryTextOnDark : DesignTokens.secondaryTextOnDark.opacity(0.28))
                    .frame(width: item.id == page ? 9 : 7, height: item.id == page ? 9 : 7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(page + 1) of \(pages.count)")
    }

    private var onboardingBottomBar: some View {
        VStack(spacing: DesignTokens.tightSpacing) {
            Button {
                advancePage()
            } label: {
                Text(page == pages.count - 1 ? "I'm ready" : "Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: DesignTokens.primaryButtonMinHeight)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.accentPurple)
            .scaleEffect(continuePressed ? 0.97 : 1)
            .animation(MotionTokens.Spring.snap, value: continuePressed)
            .accessibilityLabel(page == pages.count - 1 ? "Begin using Ahlign" : "Continue onboarding")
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

    private func advancePage() {
        continuePressed = true
        HapticFeedback.light.play()
        Task {
            try? await Task.sleep(for: .milliseconds(100))
            continuePressed = false
        }

        if page < pages.count - 1 {
            withAnimation(A11y.animation(MotionTokens.Ease.feedback) ?? .default) {
                page += 1
            }
        } else {
            finishOnboarding()
        }
    }

    private func finishOnboarding() {
        HapticFeedback.success.play()
        OnboardingStore.markSeen()
        onComplete()
        if let animation = A11y.animation(MotionTokens.Ease.feedback) {
            withAnimation(animation) {
                isPresented = false
            }
        } else {
            isPresented = false
        }
    }

    private func startFigureBreathing() {
        guard let animation = A11y.breatheLoopAnimation(duration: MotionTokens.Duration.breatheLoop) else {
            figurePulse = 0.7
            return
        }
        withAnimation(animation) {
            figurePulse = 0.9
        }
    }
}

enum OnboardingStore {
    private static let key = "hasSeenOnboarding"

    static var shouldShow: Bool {
        !UserDefaults.standard.bool(forKey: key)
    }

    static func markSeen() {
        UserDefaults.standard.set(true, forKey: key)
    }
}