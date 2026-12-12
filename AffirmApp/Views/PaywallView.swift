import StoreKit
import SwiftUI

struct PaywallView: View {
    @ObservedObject var subscriptions: SubscriptionManager
    @EnvironmentObject private var networkMonitor: NetworkMonitor
    @Environment(\.dismiss) private var dismiss
    var allowsDismiss: Bool = true

    @State private var subscribePressed = false
    @State private var isPurchasing = false
    @State private var isRestoring = false

    private var plansReady: Bool {
        !subscriptions.products.isEmpty
    }

    private var showPlanPlaceholder: Bool {
        subscriptions.isLoading && !plansReady
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                LinearGradient(
                    colors: [DesignTokens.accentPurple.opacity(0.22), .black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: DesignTokens.sectionSpacing) {
                        if !networkMonitor.isConnected {
                            OfflineBanner()
                                .padding(.horizontal, DesignTokens.horizontalPadding)
                        }
                        headerBlock
                        benefitsList
                        planSection
                        errorBlock
                    }
                    .padding(.bottom, DesignTokens.sectionSpacing)
                }
            }
            .preferredColorScheme(.dark)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                paywallBottomBar
            }
            .toolbar {
                if allowsDismiss {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Not now") { dismiss() }
                            .font(DesignTokens.Typography.subhead)
                            .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.65))
                            .accessibilityLabel("Close without subscribing")
                    }
                }
            }
            .onChange(of: subscriptions.hasPremiumAccess) { _, hasAccess in
                if hasAccess {
                    HapticFeedback.success.play()
                    dismiss()
                }
            }
            .task { await subscriptions.refresh() }
        }
    }

    // MARK: - Content

    private var headerBlock: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            Image("AppLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: DesignTokens.accentPurple.opacity(0.35), radius: 16, y: 6)
                .padding(.top, DesignTokens.tightSpacing)
                .accessibilityLabel("Ahlign")

            Text("Ahlign Premium")
                .font(DesignTokens.Typography.screenTitle)
                .foregroundStyle(DesignTokens.primaryTextOnDark)

            Group {
                if showPlanPlaceholder {
                    Text("Loading trial and pricing")
                        .redacted(reason: .placeholder)
                } else {
                    Text(trialHeadline)
                }
            }
            .font(DesignTokens.Typography.subhead)
            .multilineTextAlignment(.center)
            .foregroundStyle(DesignTokens.secondaryTextOnDark)
            .padding(.horizontal, DesignTokens.sectionSpacing)
        }
    }

    private var trialHeadline: String {
        if let trial = subscriptions.selectedProduct?.trialDescription {
            return "Start with a \(trial), then keep your full Root → Crown journey with premium voice."
        }
        return "Unlock full journeys with premium voice and customization."
    }

    private var benefitsList: some View {
        VStack(alignment: .leading, spacing: DesignTokens.tightSpacing + 2) {
            benefitRow("Full 7-step guided journeys")
            benefitRow("Premium voice for affirmations")
            benefitRow("Customize repetitions & affirmations")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .opacity(showPlanPlaceholder ? DesignTokens.secondaryFocusOpacity : 1)
    }

    @ViewBuilder
    private var planSection: some View {
        if showPlanPlaceholder {
            planPlaceholderRows
        } else if plansReady {
            VStack(spacing: DesignTokens.stackSpacing) {
                if let yearly = subscriptions.yearlyProduct {
                    planRow(product: yearly, badge: "Best value")
                }
                if let monthly = subscriptions.monthlyProduct {
                    planRow(product: monthly, badge: nil)
                }
            }
            .padding(.horizontal, DesignTokens.horizontalPadding)
            .disabled(isPurchasing || isRestoring)
        } else {
            plansUnavailableBlock
        }
    }

    private var planPlaceholderRows: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            planPlaceholderRow
            planPlaceholderRow
        }
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .redacted(reason: .placeholder)
        .accessibilityLabel("Loading subscription plans")
    }

    private var planPlaceholderRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Annual plan")
                Text("Free trial")
            }
            Spacer()
            Text("$00.00")
        }
        .font(.headline)
        .foregroundStyle(DesignTokens.primaryTextOnDark)
        .padding(DesignTokens.stackSpacing)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .background(DesignTokens.surfaceOnDark)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
    }

    private var plansUnavailableBlock: some View {
        VStack(spacing: DesignTokens.tightSpacing) {
            Label("Plans unavailable", systemImage: "wifi.exclamationmark")
                .font(DesignTokens.Typography.subhead.weight(.semibold))
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
            Group {
                #if DEBUG
                Text("For testing: Xcode → Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration → Products.storekit")
                #else
                Text("Check your internet connection and try again.")
                #endif
            }
            .font(DesignTokens.Typography.caption)
            .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
            .multilineTextAlignment(.center)
            Button("Try again") {
                Task { await subscriptions.refresh() }
            }
            .font(DesignTokens.Typography.subhead.weight(.medium))
            .padding(.top, DesignTokens.tightSpacing)
        }
        .padding(DesignTokens.horizontalPadding)
    }

    @ViewBuilder
    private var errorBlock: some View {
        if let error = subscriptions.purchaseError {
            Text(error)
                .font(DesignTokens.Typography.caption)
                .foregroundStyle(DesignTokens.destructive)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DesignTokens.horizontalPadding)
        }
    }

    // MARK: - Bottom bar (single primary CTA)

    private var paywallBottomBar: some View {
        VStack(spacing: DesignTokens.stackSpacing) {
            Button {
                Task { await startPurchase() }
            } label: {
                Group {
                    if isPurchasing {
                        ProgressView()
                            .tint(.white)
                    } else if showPlanPlaceholder {
                        Text("Start free trial")
                            .redacted(reason: .placeholder)
                    } else {
                        Text(ctaTitle)
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(minHeight: DesignTokens.primaryButtonMinHeight)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.accentPurple)
            .scaleEffect(subscribePressed ? 0.97 : 1)
            .animation(MotionTokens.Spring.snap, value: subscribePressed)
            .disabled(!canSubscribe)

            Button {
                Task { await restore() }
            } label: {
                Group {
                    if isRestoring {
                        HStack(spacing: 8) {
                            ProgressView()
                                .scaleEffect(0.85)
                            Text("Restoring…")
                        }
                    } else {
                        Text("Restore purchases")
                    }
                }
                .font(DesignTokens.Typography.subhead.weight(.medium))
                .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.6))
            }
            .disabled(isRestoring || isPurchasing)
            .accessibilityHint("Checks your Apple ID for an existing subscription")

            Text(subscriptionDisclosure)
                .font(.caption2)
                .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.38))
                .multilineTextAlignment(.center)

            legalLinksRow
        }
        .padding(.horizontal, DesignTokens.horizontalPadding)
        .padding(.top, DesignTokens.stackSpacing)
        .padding(.bottom, DesignTokens.sectionSpacing)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.35)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var canSubscribe: Bool {
        !subscriptions.isLoading
            && plansReady
            && subscriptions.selectedProduct != nil
            && !isPurchasing
            && !isRestoring
    }

    private var ctaTitle: String {
        if let trial = subscriptions.selectedProduct?.trialDescription {
            return "Start \(trial)"
        }
        if let price = subscriptions.selectedProduct?.displayPrice {
            return "Subscribe · \(price)"
        }
        return "Subscribe"
    }

    private var subscriptionDisclosure: String {
        "Payment is charged to your Apple ID. Subscriptions auto-renew until canceled. Free trial converts to a paid plan unless canceled at least 24 hours before trial ends. Manage in Settings → Apple ID → Subscriptions."
    }

    @ViewBuilder
    private var legalLinksRow: some View {
        if AppLegalLinks.hasHostedLegalPages {
            HStack(spacing: DesignTokens.sectionSpacing) {
                if let privacy = AppLegalLinks.privacyPolicyURL {
                    Link("Privacy Policy", destination: privacy)
                }
                if let terms = AppLegalLinks.termsOfUseURL {
                    Link("Terms of Use", destination: terms)
                }
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
        }
    }

    // MARK: - Actions

    private func startPurchase() async {
        guard canSubscribe else { return }
        subscribePressed = true
        isPurchasing = true
        defer {
            isPurchasing = false
            subscribePressed = false
        }
        HapticFeedback.light.play()
        await subscriptions.purchaseSelected()
        if subscriptions.hasPremiumAccess {
            HapticFeedback.success.play()
        }
    }

    private func restore() async {
        guard !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }
        HapticFeedback.light.play()
        await subscriptions.restorePurchases()
        if subscriptions.hasPremiumAccess {
            HapticFeedback.success.play()
        } else if subscriptions.purchaseError == nil {
            subscriptions.purchaseError = "No active subscription found for this Apple ID."
        }
    }

    // MARK: - Rows

    private func benefitRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(DesignTokens.accentPurple)
                .font(DesignTokens.Typography.subhead)
            Text(text)
                .font(DesignTokens.Typography.subhead)
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
        }
    }

    private func planRow(product: Product, badge: String?) -> some View {
        let selected = subscriptions.selectedProductID == product.id
        return Button {
            guard subscriptions.selectedProductID != product.id else { return }
            subscriptions.selectedProductID = product.id
            HapticFeedback.light.play()
        } label: {
            HStack(alignment: .center, spacing: DesignTokens.stackSpacing) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: DesignTokens.tightSpacing) {
                        Text(product.displayName)
                            .font(.headline)
                            .foregroundStyle(DesignTokens.primaryTextOnDark)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(DesignTokens.accentPurple.opacity(0.35))
                                .clipShape(Capsule())
                        }
                    }
                    if let trial = product.trialDescription {
                        Text(trial)
                            .font(DesignTokens.Typography.caption)
                            .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
                    }
                }
                Spacer(minLength: 8)
                Text(product.displayPrice)
                    .font(.headline)
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? DesignTokens.accentPurple : DesignTokens.secondaryTextOnDark.opacity(0.35))
                    .symbolEffect(.bounce, value: selected)
            }
            .padding(DesignTokens.stackSpacing)
            .frame(minHeight: DesignTokens.minTouchTarget + 20)
            .background(selected ? Color.white.opacity(0.12) : DesignTokens.surfaceOnDark)
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.cornerRadius)
                    .stroke(selected ? DesignTokens.accentPurple : Color.clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
            .contentShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(product.displayName), \(product.displayPrice)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}