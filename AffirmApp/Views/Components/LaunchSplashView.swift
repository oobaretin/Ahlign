import SwiftUI

struct LaunchSplashView: View {
    @State private var pulse = 0.38
    @State private var contentOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.88

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            LinearGradient(
                colors: [DesignTokens.accentPurple.opacity(0.2), .black, .pink.opacity(0.06)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: DesignTokens.stackSpacing) {
                Image("AppLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: DesignTokens.accentPurple.opacity(0.3), radius: 14, y: 4)
                    .accessibilityHidden(true)

                Text("Ahlign")
                    .font(DesignTokens.Typography.screenTitle)
                    .foregroundStyle(DesignTokens.primaryTextOnDark)

                Text("Root → Crown")
                    .font(DesignTokens.Typography.subhead)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))

                ZStack {
                    Circle()
                        .stroke(DesignTokens.accentPurple.opacity(pulse * 0.45), lineWidth: 2)
                        .frame(width: 28, height: 28)
                        .scaleEffect(ringScale)

                    Circle()
                        .fill(DesignTokens.accentPurple.opacity(pulse))
                        .frame(width: 10, height: 10)
                        .shadow(color: DesignTokens.accentPurple.opacity(pulse), radius: 12)
                }
                .padding(.top, DesignTokens.tightSpacing)
            }
            .opacity(contentOpacity)
        }
        .preferredColorScheme(.dark)
        .onAppear { runSplashEntrance() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Ahlign, loading")
    }

    private func runSplashEntrance() {
        if let fade = A11y.animation(MotionTokens.Ease.feedback) {
            withAnimation(fade) {
                contentOpacity = 1
            }
        } else {
            contentOpacity = 1
        }

        guard let breathe = A11y.breatheLoopAnimation(duration: MotionTokens.Duration.breatheLoop) else {
            pulse = 0.85
            ringScale = 1
            return
        }
        withAnimation(breathe) {
            pulse = 1
            ringScale = 1.06
        }
    }
}