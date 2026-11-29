import UIKit

/// Central haptics for success pulses and light navigation feedback (principle 1).
enum HapticFeedback {
    case success
    case light
    case medium
    case soft

    func play() {
        switch self {
        case .success:
            UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.9)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.65)
            }
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .soft:
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }
}