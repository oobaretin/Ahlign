import SwiftUI

struct RepetitionProgressRing: View {
    enum Kind {
        case journeyStep
        case repetition

        var accessibilityPrefix: String {
            switch self {
            case .journeyStep: return "Step"
            case .repetition: return "Repetition"
            }
        }
    }

    let current: Int
    let total: Int
    let color: Color
    var kind: Kind = .repetition

    private var progress: CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(current) / CGFloat(total)
    }

    private var goalProgress: Double {
        guard total > 0 else { return 0 }
        return Double(current) / Double(total)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(progressAnimation, value: progress)
            HStack(spacing: 0) {
                Text("\(current)")
                    .monospacedDigit()
                Text("/")
                Text("\(total)")
                    .monospacedDigit()
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white.opacity(0.85))
            .animation(progressAnimation, value: current)
        }
        .frame(width: 44, height: 44)
        .accessibilityLabel("\(kind.accessibilityPrefix) \(current) of \(total)")
    }

    private var progressAnimation: Animation? {
        guard !A11y.prefersReducedMotion else { return nil }
        return MotionTokens.goalGradientAnimation(progress: goalProgress)
    }
}