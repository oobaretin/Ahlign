import SwiftUI

/// Streak line with tabular digits so counts do not shift layout (ios-polish).
struct StreakCountLabel: View {
    let days: Int
    var font: Font = DesignTokens.Typography.caption.weight(.semibold)
    var foreground: Color = DesignTokens.secondaryTextOnDark

    var body: some View {
        HStack(spacing: 0) {
            Text("Streak · ")
            Text("\(days)")
                .monospacedDigit()
            Text(days == 1 ? " day" : " days")
        }
        .font(font)
        .foregroundStyle(foreground)
    }
}