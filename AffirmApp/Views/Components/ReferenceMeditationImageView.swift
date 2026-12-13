import SwiftUI
import UIKit

struct ReferenceMeditationImageView: View {
    var style: MeditationFigureStyle

    var body: some View {
        GeometryReader { geo in
            let container = geo.size
            if MeditationChakraLayout.hasArtwork {
                Image(MeditationChakraLayout.artworkName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: container.width, height: container.height)
                    .mask {
                        ArtworkRadialFeatherMask(containerSize: container)
                    }
                    .accessibilityHidden(true)
            } else {
                StippledMeditationOutlineView(style: style)
                    .frame(width: container.width, height: container.height)
            }
        }
    }
}

/// Soft falloff at the fitted artwork bounds (no rectangular matte).
struct ArtworkRadialFeatherMask: View {
    var containerSize: CGSize

    var body: some View {
        let imageSize = MeditationChakraLayout.artworkPixelSize ?? CGSize(width: 764, height: 1024)
        let rect = MeditationChakraLayout.fittedRect(container: containerSize, imageSize: imageSize)
        let featherWidth = rect.width * 1.04
        let featherHeight = rect.height * 1.06
        let endRadius = max(featherWidth, featherHeight) * 0.5

        ZStack {
            Color.clear
            RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: .white, location: 0),
                    .init(color: .white, location: 0.62),
                    .init(color: .white.opacity(0.4), location: 0.84),
                    .init(color: .clear, location: 1),
                ]),
                center: .center,
                startRadius: 0,
                endRadius: endRadius
            )
            .frame(width: featherWidth, height: featherHeight)
            .position(x: rect.midX, y: rect.midY)
        }
        .frame(width: containerSize.width, height: containerSize.height)
    }
}