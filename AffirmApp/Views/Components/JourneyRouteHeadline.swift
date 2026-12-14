import SwiftUI

/// Root → Crown arc with optional duration; shared by Home journey drawer peek and expanded header.
struct JourneyRouteHeadline: View {
    var minutes: Int?
    var metadataPlaceholder: Bool
    var font: Font = DesignTokens.Typography.sessionPhase

    var body: some View {
        Group {
            if metadataPlaceholder {
                Text("Root → Crown · ~15 min")
                    .redacted(reason: .placeholder)
            } else {
                HStack(spacing: 0) {
                    Text("Root")
                        .foregroundStyle(ChakraStep.root.color)
                    Text(" → ")
                        .foregroundStyle(DesignTokens.secondaryTextOnDark)
                    Text("Crown")
                        .foregroundStyle(ChakraStep.crown.color)
                    if let minutes {
                        Text(" · ~")
                            .foregroundStyle(DesignTokens.secondaryTextOnDark)
                        Text("\(minutes)")
                            .monospacedDigit()
                            .foregroundStyle(DesignTokens.secondaryTextOnDark)
                        Text(" min")
                            .foregroundStyle(DesignTokens.secondaryTextOnDark)
                    }
                }
            }
        }
        .font(font)
        .lineLimit(1)
        .minimumScaleFactor(0.9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        if let minutes {
            return "Root to Crown journey, about \(minutes) minutes"
        }
        return "Root to Crown journey"
    }
}