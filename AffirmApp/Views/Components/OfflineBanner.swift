import SwiftUI

struct OfflineBanner: View {
    var body: some View {
        Label("You're offline. Voice and subscriptions need internet.", systemImage: "wifi.slash")
            .font(DesignTokens.Typography.caption.weight(.medium))
            .foregroundStyle(DesignTokens.primaryTextOnDark)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DesignTokens.stackSpacing)
            .padding(.vertical, DesignTokens.tightSpacing)
            .background(DesignTokens.destructive.opacity(0.22))
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
            .accessibilityLabel("Offline. Voice and subscriptions need internet.")
    }
}