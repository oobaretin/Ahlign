import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @ObservedObject var viewModel: SessionViewModel
    @State private var showPaywall = false
    @State private var debugAPIKey = ""
    @State private var isRestoring = false
    @State private var showAdvancedAudio = false
    @State private var remindersDenied = false

    private var subscriptionPlaceholder: Bool {
        subscriptions.isLoading && !subscriptions.hasPremiumAccess
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            settingsList
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.black, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear {
            viewModel.settings.hydrateCredentialFromSecureStores()
            debugAPIKey = ""
        }
        .onDisappear { viewModel.saveSetup() }
        .sheet(isPresented: $showPaywall) {
            PaywallView(subscriptions: subscriptions)
        }
        .task {
            await subscriptions.refresh()
            viewModel.hasPremiumAccess = subscriptions.hasPremiumAccess
        }
        .onChange(of: subscriptions.hasPremiumAccess) { _, hasAccess in
            viewModel.hasPremiumAccess = hasAccess
        }
        .onChange(of: viewModel.settings.voiceEnabled) { _, _ in viewModel.saveSetup() }
        .onChange(of: viewModel.settings.tapToAdvance) { _, _ in viewModel.saveSetup() }
        .onChange(of: viewModel.settings.affirmationIntervalSeconds) { _, _ in viewModel.saveSetup() }
        .onChange(of: viewModel.settings.defaultRepetitionsPerChakra) { _, _ in viewModel.saveSetup() }
        .onChange(of: viewModel.settings.dailyReminderEnabled) { _, enabled in
            viewModel.saveSetup()
            Task { await syncDailyReminder(preferEnabled: enabled) }
        }
        .onChange(of: viewModel.settings.reminderHour) { _, _ in
            viewModel.saveSetup()
            Task { await syncDailyReminder(preferEnabled: viewModel.settings.dailyReminderEnabled) }
        }
        .onChange(of: viewModel.settings.reminderMinute) { _, _ in
            viewModel.saveSetup()
            Task { await syncDailyReminder(preferEnabled: viewModel.settings.dailyReminderEnabled) }
        }
    }

    private var settingsList: some View {
        List {
            subscriptionSection
            sessionSection
            reminderSection
            defaultsSection
            accessibilitySection
            legalSection
            #if DEBUG
            advancedAudioSection
            #endif
        }
        .scrollContentBackground(.hidden)
        .listStyle(.insetGrouped)
        .listRowBackground(DesignTokens.surfaceOnDark)
        .tint(DesignTokens.accentPurple)
    }

    // MARK: - Sections

    private var subscriptionSection: some View {
        Section {
            if subscriptionPlaceholder {
                Label("Premium status", systemImage: "checkmark.seal")
                    .redacted(reason: .placeholder)
            } else if subscriptions.hasPremiumAccess {
                Label("Premium active", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                    .accessibilityLabel("Premium subscription active")
            } else {
                Button {
                    showPaywall = true
                    HapticFeedback.light.play()
                } label: {
                    Text("Start free trial")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityHint("Opens subscription options")
            }

            Button {
                Task { await restorePurchases() }
            } label: {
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
            .disabled(isRestoring || subscriptionPlaceholder)
        } header: {
            Text("Subscription")
        } footer: {
            Text("Voice and full journeys require an active subscription.")
                .font(DesignTokens.Typography.caption)
        }
    }

    private var sessionSection: some View {
        Section {
            Toggle("Voice during session", isOn: $viewModel.settings.voiceEnabled)
                .accessibilityHint("Speaks affirmations with premium ElevenLabs voice when subscribed")

            Toggle("Tap to advance repetition", isOn: $viewModel.settings.tapToAdvance)
                .accessibilityHint("Tap the figure or Next during a session to skip ahead")

            VStack(alignment: .leading, spacing: DesignTokens.tightSpacing) {
                Text("Pause between affirmations")
                    .font(DesignTokens.Typography.subhead)
                    .foregroundStyle(DesignTokens.primaryTextOnDark)
                Text("\(viewModel.settings.affirmationIntervalSeconds, specifier: "%.1f") seconds")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.65))
                    .contentTransition(.numericText())
                Slider(
                    value: $viewModel.settings.affirmationIntervalSeconds,
                    in: 1 ... 5,
                    step: 0.5
                )
                .accessibilityLabel("Interval between affirmations")
                .accessibilityValue("\(viewModel.settings.affirmationIntervalSeconds, specifier: "%.1f") seconds")
            }
            .padding(.vertical, 4)
        } header: {
            Text("Session")
        } footer: {
            #if DEBUG
            Text("Voice uses ElevenLabs when you’re subscribed and the API key is set in Secrets.xcconfig.")
            #else
            Text("Voice uses ElevenLabs when you’re subscribed.")
            #endif
        }
    }

    private var reminderSection: some View {
        Section {
            Toggle("Daily reminder", isOn: $viewModel.settings.dailyReminderEnabled)
                .accessibilityHint("Local notification to return for a journey")

            if viewModel.settings.dailyReminderEnabled {
                DatePicker(
                    "Reminder time",
                    selection: reminderTimeBinding,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityLabel("Daily reminder time")
            }
        } header: {
            Text("Habit")
        } footer: {
            if remindersDenied {
                Text("Notifications are off. Enable them for Ahlign in Settings → Notifications.")
                    .foregroundStyle(DesignTokens.destructive.opacity(0.9))
            } else {
                Text("A gentle nudge to open Ahlign — no account required.")
            }
        }
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                parts.hour = viewModel.settings.reminderHour
                parts.minute = viewModel.settings.reminderMinute
                return Calendar.current.date(from: parts) ?? Date()
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                viewModel.settings.reminderHour = parts.hour ?? 8
                viewModel.settings.reminderMinute = parts.minute ?? 0
            }
        )
    }

    private var defaultsSection: some View {
        Section {
            Stepper(
                value: $viewModel.settings.defaultRepetitionsPerChakra,
                in: 1 ... 99
            ) {
                Text("Default repetitions: \(viewModel.settings.defaultRepetitionsPerChakra)")
                    .contentTransition(.numericText())
            }
            .accessibilityLabel("Default repetitions per center")

            Button("Apply default to all centers") {
                viewModel.applyDefaultRepetitionsToAll()
                HapticFeedback.success.play()
            }
            .font(DesignTokens.Typography.subhead.weight(.medium))
        } header: {
            Text("Defaults")
        } footer: {
            Text("Used when you reset or apply defaults from Customize.")
        }
    }

    private var legalSection: some View {
        Section {
            if let privacy = AppLegalLinks.privacyPolicyURL {
                Link("Privacy Policy", destination: privacy)
            }
            if let terms = AppLegalLinks.termsOfUseURL {
                Link("Terms of Use", destination: terms)
            }
        } header: {
            Text("Legal")
        }
    }

    private var accessibilitySection: some View {
        Section {
            Label {
                Text("Reduce Motion")
            } icon: {
                Image(systemName: "figure.walk.motion")
            }
            Text(
                A11y.prefersReducedMotion
                    ? "On — Ahlign uses shorter, simpler motion."
                    : "Off — Ahlign uses glow and breathe animations."
            )
            .font(DesignTokens.Typography.caption)
            .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.75))
        } header: {
            Text("Accessibility")
        } footer: {
            Text("Change motion in Settings → Accessibility → Motion → Reduce Motion. Dynamic Type and VoiceOver are supported throughout the app.")
        }
    }

    #if DEBUG
    private var advancedAudioSection: some View {
        Section(isExpanded: $showAdvancedAudio) {
            if VoiceSecrets.bundledKeyRejectedForFormat {
                Label(
                    "Secrets.xcconfig has a non-sk_ key. Use your API key from elevenlabs.io → Profile.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(DesignTokens.Typography.caption)
                .foregroundStyle(.orange)
            } else if VoiceSecrets.hasBundledAPIKey {
                Label("ElevenLabs key embedded from Secrets.xcconfig", systemImage: "checkmark.circle")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(.green)
            } else {
                Text("Key missing from build — save Secrets.xcconfig, then Build & Run in Xcode.")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(.orange)
            }

            SecureField("ElevenLabs API key (starts with sk_)", text: $debugAPIKey)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            TextField("Voice ID", text: $viewModel.settings.elevenLabsVoiceID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            Button("Apply API key override") {
                guard VoiceSecrets.isPlausibleAPIKey(debugAPIKey) else { return }
                viewModel.settings.elevenLabsAPIKey = debugAPIKey
                KeychainStorage.setElevenLabsAPIKey(debugAPIKey)
                viewModel.saveSetup()
                HapticFeedback.success.play()
            }
            .disabled(!VoiceSecrets.isPlausibleAPIKey(debugAPIKey))

            Button("Clear API override (use Secrets.xcconfig)", role: .destructive) {
                KeychainStorage.deleteElevenLabsAPIKey()
                debugAPIKey = ""
                viewModel.settings.hydrateCredentialFromSecureStores()
                viewModel.saveSetup()
            }

            Text("API key is sk_… from ElevenLabs. Voice ID is \(ElevenLabsDefaults.voiceID).")
                .font(DesignTokens.Typography.caption)
                .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
        } header: {
            Text("Advanced audio (debug)")
        }
    }
    #endif

    private func restorePurchases() async {
        guard !isRestoring else { return }
        isRestoring = true
        defer { isRestoring = false }
        HapticFeedback.light.play()
        await subscriptions.restorePurchases()
        if subscriptions.hasPremiumAccess {
            HapticFeedback.success.play()
        }
    }

    private func syncDailyReminder(preferEnabled: Bool) async {
        let settings = viewModel.settings
        guard preferEnabled else {
            remindersDenied = false
            await NotificationScheduler.syncDailyReminder(enabled: false, hour: 0, minute: 0)
            return
        }

        let granted = await NotificationScheduler.requestAuthorization()
        remindersDenied = !granted
        if granted {
            HapticFeedback.success.play()
        }

        await NotificationScheduler.syncDailyReminder(
            enabled: settings.dailyReminderEnabled && granted,
            hour: settings.reminderHour,
            minute: settings.reminderMinute
        )
    }
}