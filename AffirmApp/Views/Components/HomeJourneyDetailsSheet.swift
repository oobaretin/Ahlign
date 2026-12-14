import SwiftUI

enum HomeJourneyDetent: String, CaseIterable {
    case peek
    case medium
    case large

    var height: CGFloat {
        switch self {
        case .peek: 52
        case .medium: 210
        case .large: min(380, UIScreen.main.bounds.height * 0.44)
        }
    }

    mutating func snap(upward: Bool) {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self) else { return }
        if upward, index < all.count - 1 {
            self = all[index + 1]
        } else if !upward, index > 0 {
            self = all[index - 1]
        }
    }
}

/// Inline journey details above Home bottom actions (replaces modal sheet).
struct HomeJourneyDetailsDrawer: View {
    @Binding var detent: HomeJourneyDetent
    @ObservedObject var viewModel: SessionViewModel
    var metadataPlaceholder: Bool

    @GestureState private var dragOffset: CGFloat = 0

    private var displayedHeight: CGFloat {
        max(HomeJourneyDetent.peek.height, detent.height - dragOffset)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
            dragHandle

            if detent == .peek {
                peekLabel
            } else {
                ScrollView {
                    HomeJourneyDetailsContent(
                        viewModel: viewModel,
                        metadataPlaceholder: metadataPlaceholder
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: displayedHeight - 28)
            }
        }
        .frame(height: displayedHeight, alignment: .top)
        .clipped()
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .padding(.bottom, DesignTokens.tightSpacing)
        .background {
            RoundedRectangle(cornerRadius: DesignTokens.cardCornerRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: DesignTokens.cardCornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.08), lineWidth: 1)
                }
        }
        .gesture(expandCollapseGesture)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Journey details")
        .accessibilityHint("Swipe up or down to expand or collapse")
    }

    private var dragHandle: some View {
        Capsule()
            .fill(DesignTokens.tertiaryTextOnDark)
            .frame(width: 36, height: 5)
            .frame(maxWidth: .infinity)
            .padding(.top, DesignTokens.tightSpacing)
            .accessibilityHidden(true)
    }

    private var peekLabel: some View {
        JourneyRouteHeadline(
            minutes: metadataPlaceholder ? nil : viewModel.estimatedMinutes,
            metadataPlaceholder: metadataPlaceholder
        )
    }

    private var expandCollapseGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($dragOffset) { value, state, _ in
                state = value.translation.height
            }
            .onEnded { value in
                let upward = value.translation.height < -24
                let downward = value.translation.height > 24
                if upward {
                    detent.snap(upward: true)
                } else if downward {
                    detent.snap(upward: false)
                }
                if let animation = A11y.animation(MotionTokens.Ease.standard) {
                    withAnimation(animation) {
                        _ = detent
                    }
                }
            }
    }
}

struct HomeJourneyDetailsContent: View {
    @ObservedObject var viewModel: SessionViewModel
    var metadataPlaceholder: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.stackSpacing) {
            JourneyRouteHeadline(
                minutes: metadataPlaceholder ? nil : viewModel.estimatedMinutes,
                metadataPlaceholder: metadataPlaceholder
            )

            affirmationBlock

            historyBlock
                .padding(.top, DesignTokens.tightSpacing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, DesignTokens.tightSpacing)
    }

    @ViewBuilder
    private var affirmationBlock: some View {
        VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
            Text("Affirmations")
                .font(DesignTokens.Typography.caption.weight(.semibold))
                .foregroundStyle(DesignTokens.tertiaryTextOnDark)
                .tracking(0.4)

            if metadataPlaceholder {
                VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                    Text("Opening affirmation preview")
                    Text("Closing affirmation preview")
                }
                .font(DesignTokens.Typography.subhead.weight(.medium))
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
                .redacted(reason: .placeholder)
            } else {
                let root = viewModel.configuration(for: .root).affirmation.english
                let crown = viewModel.configuration(for: .crown).affirmation.english
                Text(root)
                    .font(DesignTokens.Typography.subhead.weight(.medium))
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text("…")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.tertiaryTextOnDark)
                Text(crown)
                    .font(DesignTokens.Typography.subhead.weight(.medium))
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var historyBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            if metadataPlaceholder {
                Text("Last journey · —")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.tertiaryTextOnDark)
                    .redacted(reason: .placeholder)
            } else {
                if let relative = viewModel.stats.lastJourneyRelativeLabel {
                    Text("Last journey · \(relative)")
                        .font(DesignTokens.Typography.caption)
                        .foregroundStyle(DesignTokens.tertiaryTextOnDark)
                }
                if viewModel.stats.completedJourneys > 0 {
                    HStack(spacing: 0) {
                        Text("\(viewModel.stats.completedJourneys)")
                            .monospacedDigit()
                        Text(viewModel.stats.completedJourneys == 1 ? " journey completed" : " journeys completed")
                    }
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.tertiaryTextOnDark)
                } else if viewModel.stats.lastJourneyRelativeLabel == nil {
                    Text("No journeys completed yet")
                        .font(DesignTokens.Typography.caption)
                        .foregroundStyle(DesignTokens.tertiaryTextOnDark)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}