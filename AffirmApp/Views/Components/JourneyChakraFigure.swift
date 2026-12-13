import SwiftUI

/// Wraps `MeditationFigureView` with shared width, centering, and height for Home → Journey → End.
struct JourneyChakraFigure<Figure: View>: View {
    var namespace: Namespace.ID?
    var layoutHeight: CGFloat
    @ViewBuilder var figure: () -> Figure

    var body: some View {
        figure()
            .frame(maxWidth: .infinity)
            .frame(height: layoutHeight, alignment: .center)
            .padding(.horizontal, DesignTokens.JourneyLayout.figureHorizontalPadding)
            .frame(maxWidth: .infinity, alignment: .center)
            .journeyFigureMatchedGeometry(namespace: namespace)
    }
}

extension View {
    func journeyFigureMatchedGeometry(namespace: Namespace.ID?) -> some View {
        modifier(JourneyFigureMatchedGeometryModifier(namespace: namespace))
    }
}

private struct JourneyFigureMatchedGeometryModifier: ViewModifier {
    var namespace: Namespace.ID?

    func body(content: Content) -> some View {
        if let namespace, !A11y.prefersReducedMotion {
            content.matchedGeometryEffect(
                id: DesignTokens.JourneyLayout.figureGeometryID,
                in: namespace,
                properties: .frame,
                anchor: DesignTokens.JourneyLayout.figureVerticalAnchor
            )
        } else {
            content
        }
    }
}