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
        /// Journey player — larger, readable at a glance.
        static let sessionAffirmation = Font.system(.title2).weight(.medium)
        static let caption = Font.caption
        static let subhead = Font.subheadline
    }

    /// Shared chakra figure layout (Home, Journey, End).
    enum JourneyLayout {
        /// Space between figure glow and affirmation copy.
        static let affirmationBelowFigureSpacing: CGFloat = 12
        static let figureGeometryID = "journeyChakraFigure"
        /// Matches Home horizontal inset (`horizontalPadding * 0.5`).
        static let figureHorizontalPadding: CGFloat = 10
        static let figureMaxHeightCap: CGFloat = 520
        static let figureMinHeight: CGFloat = 184
        static let figureVerticalAnchor: UnitPoint = .center
        /// Home header band (title + streak); hero figure begins below this.
        static let heroTopChrome: CGFloat = 76

        /// Same sizing as original Home (`maxHeight: 520` below the header). Use on Journey and End for continuity.
        static func homeHeroFigureHeight(contentHeight: CGFloat, extraAbove: CGFloat = 0) -> CGFloat {
            let budget = contentHeight - heroTopChrome - extraAbove
            return max(figureMinHeight, min(figureMaxHeightCap, budget))
        }

        static func resolvedFigureHeight(availableHeight: CGFloat, reservedBottom: CGFloat = 0) -> CGFloat {
            let budget = availableHeight - reservedBottom - stackSpacing
            let clamped = min(figureMaxHeightCap, budget)
            return max(figureMinHeight, clamped)
        }
    }
}

/// Soft fade behind bottom CTAs (Home, Journey, End) instead of a material band.
struct BottomChromeScrim: View {
    var body: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: Color.black.opacity(0.45), location: 0.4),
                .init(color: Color.black.opacity(0.9), location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea(edges: .bottom)
    }
}