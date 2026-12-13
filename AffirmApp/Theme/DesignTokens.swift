import SwiftUI

enum DesignTokens {
    // MARK: - Spacing (8pt grid)

    static let horizontalPadding: CGFloat = 20
    static let buttonHorizontalPadding: CGFloat = 20
    static let sectionSpacing: CGFloat = 24
    static let stackSpacing: CGFloat = 16
    static let tightSpacing: CGFloat = 8

    // MARK: - Touch targets (Fitts's Law)

    /// Apple HIG minimum; primary actions should meet or exceed this.
    static let minTouchTarget: CGFloat = 44
    static let primaryButtonMinHeight: CGFloat = 52
    static let cornerRadius: CGFloat = 14
    static let cardCornerRadius: CGFloat = 16

    // MARK: - Color

    static let accent = Color("AccentColor", bundle: nil)
    static let accentPurple = Color(red: 0.6, green: 0.35, blue: 1)
    /// Dimmed secondary content during staged focus (principle 6).
    static let secondaryFocusOpacity: Double = 0.38
    static let primaryTextOnDark = Color.white
    /// ~4.5:1 contrast on true black (WCAG AA, body/caption).
    static let secondaryTextOnDark = Color.white.opacity(0.78)
    /// De-emphasized but still AA-friendly on black for caption-sized type.
    static let tertiaryTextOnDark = Color.white.opacity(0.70)
    static let destructive = Color.red.opacity(0.92)
    static let surfaceOnDark = Color.white.opacity(0.08)

    enum Typography {
        static let screenTitle = Font.system(.title2, design: .rounded).weight(.bold)
        static let sessionPhase = Font.system(.subheadline, design: .rounded).weight(.semibold)
        static let affirmation = Font.system(.title3).weight(.medium)
        static let caption = Font.caption
        static let subhead = Font.subheadline
    }
}