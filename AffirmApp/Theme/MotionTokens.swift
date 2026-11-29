import SwiftUI
import UIKit

/// Shared motion timing and springs. Respects Reduce Motion via `A11y.prefersReducedMotion`.
enum MotionTokens {
    enum Duration {
        /// Under ~400ms — tap acknowledgement (Doherty threshold).
        static let feedback: TimeInterval = 0.32
        static let standard: TimeInterval = 0.45
        static let emphasis: TimeInterval = 0.55
        /// Session chakra pulse (full in/out).
        static let pulseIn: TimeInterval = 0.45
        static let pulseHold: TimeInterval = 0.55
        static let pulseOut: TimeInterval = 0.4
        /// Ambient loops (home, splash) — only when motion allowed.
        static let breatheLoop: TimeInterval = 2.8
        static let preparingLoop: TimeInterval = 0.75
    }

    enum Spring {
        /// Rubber-band style snap (gestures, release).
        static let rubberBand = Animation.spring(response: 0.42, dampingFraction: 0.62)
        static let snap = Animation.spring(response: 0.38, dampingFraction: 0.78)
        static let gentle = Animation.spring(response: 0.5, dampingFraction: 0.86)
    }

    enum Ease {
        static let standard = Animation.easeInOut(duration: Duration.standard)
        static let feedback = Animation.easeOut(duration: Duration.feedback)
        static let pulse = Animation.easeInOut(duration: Duration.pulseIn)
    }

    /// Stagger for staged focus (principle 6).
    static func staggerDelay(index: Int, step: TimeInterval = 0.05) -> TimeInterval {
        TimeInterval(index) * step
    }
}

enum A11y {
    static var prefersReducedMotion: Bool {
        UIAccessibility.isReduceMotionEnabled
    }

    /// Runs `animated` work with motion, or `reduced` when Reduce Motion is on.
    static func withMotion(
        animated: () -> Void,
        reduced: (() -> Void)? = nil
    ) {
        if prefersReducedMotion {
            reduced?() ?? animated()
        } else {
            animated()
        }
    }

    /// Animation to use for a given emphasis level, or `nil` when motion is reduced (apply state without animation).
    static func animation(_ animation: Animation, whenReduced replacement: Animation? = nil) -> Animation? {
        prefersReducedMotion ? replacement : animation
    }

    static func breatheLoopAnimation(duration: TimeInterval) -> Animation? {
        guard !prefersReducedMotion else { return nil }
        return .easeInOut(duration: duration).repeatForever(autoreverses: true)
    }
}

extension View {
    /// Applies animation only when Reduce Motion is off.
    func motionAnimation(_ animation: Animation?, value: some Equatable) -> some View {
        Group {
            if let animation, !A11y.prefersReducedMotion {
                self.animation(animation, value: value)
            } else {
                self
            }
        }
    }
}