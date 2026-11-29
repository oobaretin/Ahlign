import SwiftUI

struct SetupView: View {
    @ObservedObject var viewModel: SessionViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedStep: ChakraStep = .root
    @State private var affirmationsExpanded = false
    @State private var savePressed = false
    @State private var isSaving = false

    private var configIndex: Int? {
        viewModel.configurations.firstIndex(where: { $0.step == selectedStep })
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            LinearGradient(
                colors: [selectedStep.color.opacity(0.12), .black, .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .animation(A11y.animation(MotionTokens.Ease.standard) ?? .default, value: selectedStep)

            if let index = configIndex {
                setupContent(configurationIndex: index)
            } else {
                configurationEmptyState
            }
        }
        .navigationTitle("Customize")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.black, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                setupOverflowMenu
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            setupBottomBar
        }
        .onDisappear { viewModel.saveSetup() }
    }

    // MARK: - Main

    private func setupContent(configurationIndex index: Int) -> some View {
        let step = selectedStep
        let config = viewModel.configurations[index]
        let affirmations = AffirmationLibrary.affirmations(for: step)

        return VStack(spacing: 0) {
            Text("Tune one center at a time. Changes apply to your next journey.")
                .font(DesignTokens.Typography.subhead)
                .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, DesignTokens.horizontalPadding)
                .padding(.top, DesignTokens.tightSpacing)
                .padding(.bottom, DesignTokens.stackSpacing)

            SetupStepRail(selectedStep: $selectedStep)
                .padding(.bottom, DesignTokens.stackSpacing)

            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.sectionSpacing) {
                    stepFocusHeader(step: step)
                        .id(step)

                    affirmationHero(text: config.affirmation.english, step: step)

                    affirmationPickerCard(
                        index: index,
                        affirmations: affirmations,
                        step: step
                    )

                    repetitionsCard(index: index, step: step)
                }
                .padding(.horizontal, DesignTokens.horizontalPadding)
                .padding(.bottom, DesignTokens.sectionSpacing)
            }
        }
    }

    private func stepFocusHeader(step: ChakraStep) -> some View {
        HStack(spacing: DesignTokens.tightSpacing) {
            Text("\(step.rawValue)")
                .font(.caption.weight(.bold))
                .foregroundStyle(step.color)
                .frame(width: 28, height: 28)
                .background(step.color.opacity(0.18))
                .clipShape(Circle())
            Text(step.headerPhrase)
                .font(DesignTokens.Typography.sessionPhase)
                .foregroundStyle(step.color)
                .contentTransition(.numericText())
            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(step.rawValue), \(step.headerPhrase)")
    }

    private func affirmationHero(text: String, step: ChakraStep) -> some View {
        Text(text)
            .font(DesignTokens.Typography.affirmation)
            .foregroundStyle(DesignTokens.primaryTextOnDark)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DesignTokens.sectionSpacing)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.cardCornerRadius)
                    .fill(DesignTokens.surfaceOnDark)
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignTokens.cardCornerRadius)
                            .stroke(step.color.opacity(0.35), lineWidth: 1)
                    )
            )
            .accessibilityAddTraits(.isHeader)
    }

    private func affirmationPickerCard(
        index: Int,
        affirmations: [Affirmation],
        step: ChakraStep
    ) -> some View {
        DisclosureGroup(isExpanded: $affirmationsExpanded) {
            if affirmations.isEmpty {
                Text("No affirmations for this step.")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.6))
                    .padding(.vertical, DesignTokens.tightSpacing)
            } else {
                VStack(spacing: DesignTokens.tightSpacing) {
                    ForEach(affirmations) { affirmation in
                        affirmationOptionRow(
                            affirmation: affirmation,
                            index: index,
                            step: step
                        )
                    }
                }
                .padding(.top, DesignTokens.tightSpacing)
            }
        } label: {
            Label("Choose affirmation", systemImage: "text.quote")
                .font(DesignTokens.Typography.subhead.weight(.medium))
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
        }
        .tint(step.color)
        .padding(DesignTokens.stackSpacing)
        .background(DesignTokens.surfaceOnDark)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
        .onChange(of: selectedStep) { _, _ in
            affirmationsExpanded = false
        }
    }

    private func affirmationOptionRow(
        affirmation: Affirmation,
        index: Int,
        step: ChakraStep
    ) -> some View {
        let isSelected = viewModel.configurations[index].selectedAffirmationID == affirmation.id
        return Button {
            guard viewModel.configurations[index].selectedAffirmationID != affirmation.id else { return }
            viewModel.configurations[index].selectedAffirmationID = affirmation.id
            HapticFeedback.light.play()
            withAnimation(A11y.animation(MotionTokens.Ease.feedback) ?? .default) {
                affirmationsExpanded = false
            }
        } label: {
            HStack(alignment: .top, spacing: DesignTokens.stackSpacing) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? step.color : DesignTokens.secondaryTextOnDark.opacity(0.4))
                    .symbolEffect(.bounce, value: isSelected)
                Text(affirmation.english)
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.primaryTextOnDark.opacity(isSelected ? 1 : 0.82))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: DesignTokens.minTouchTarget, alignment: .center)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(affirmation.english)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func repetitionsCard(index: Int, step: ChakraStep) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.stackSpacing) {
            Text("Repetitions")
                .font(DesignTokens.Typography.caption)
                .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.55))

            HStack(spacing: DesignTokens.sectionSpacing) {
                repetitionStepButton(symbol: "minus") {
                    decrementRepetitions(at: index)
                }
                .accessibilityLabel("Decrease repetitions")

                Text("\(viewModel.configurations[index].repetitionCount)")
                    .font(.title2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(step.color)
                    .frame(minWidth: 48)
                    .contentTransition(.numericText())
                    .accessibilityLabel("\(viewModel.configurations[index].repetitionCount) repetitions")

                repetitionStepButton(symbol: "plus") {
                    incrementRepetitions(at: index)
                }
                .accessibilityLabel("Increase repetitions")

                Spacer()

                Text("1–99")
                    .font(DesignTokens.Typography.caption)
                    .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.45))
            }
        }
        .padding(DesignTokens.stackSpacing)
        .background(DesignTokens.surfaceOnDark)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
    }

    private func repetitionStepButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                .background(Color.white.opacity(0.06))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(DesignTokens.primaryTextOnDark)
    }

    private var setupBottomBar: some View {
        VStack(spacing: DesignTokens.tightSpacing) {
            Text("About \(viewModel.estimatedMinutes) min for full journey")
                .font(DesignTokens.Typography.caption)
                .foregroundStyle(DesignTokens.secondaryTextOnDark.opacity(0.5))

            Button {
                saveAndContinue()
            } label: {
                Text(isSaving ? "Saved" : "Save & continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: DesignTokens.primaryButtonMinHeight)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.accentPurple)
            .scaleEffect(savePressed ? 0.97 : 1)
            .animation(MotionTokens.Spring.snap, value: savePressed)
            .disabled(isSaving)
            .accessibilityLabel("Save customization and return home")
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

    private var setupOverflowMenu: some View {
        Menu {
            Button("Apply default reps to all steps") {
                viewModel.applyDefaultRepetitionsToAll()
                HapticFeedback.success.play()
            }
            Button("Reset all steps to defaults", role: .destructive) {
                viewModel.resetConfigurationsToDefaults()
                HapticFeedback.medium.play()
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.body.weight(.medium))
                .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
        }
        .accessibilityLabel("More setup options")
    }

    private var configurationEmptyState: some View {
        VStack(spacing: DesignTokens.sectionSpacing) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(DesignTokens.destructive)
            Text("Couldn’t load your journey settings.")
                .font(DesignTokens.Typography.subhead)
                .foregroundStyle(DesignTokens.secondaryTextOnDark)
                .multilineTextAlignment(.center)
            Button("Restore defaults") {
                viewModel.resetConfigurationsToDefaults()
                selectedStep = .root
                HapticFeedback.success.play()
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.accentPurple)
            Spacer()
        }
        .padding(DesignTokens.horizontalPadding)
    }

    // MARK: - Actions

    private func incrementRepetitions(at index: Int) {
        let next = min(99, viewModel.configurations[index].repetitionCount + 1)
        guard next != viewModel.configurations[index].repetitionCount else { return }
        viewModel.configurations[index].repetitionCount = next
        HapticFeedback.soft.play()
    }

    private func decrementRepetitions(at index: Int) {
        let next = max(1, viewModel.configurations[index].repetitionCount - 1)
        guard next != viewModel.configurations[index].repetitionCount else { return }
        viewModel.configurations[index].repetitionCount = next
        HapticFeedback.soft.play()
    }

    private func saveAndContinue() {
        guard !isSaving else { return }
        isSaving = true
        savePressed = true
        viewModel.saveSetup()
        HapticFeedback.success.play()

        Task {
            try? await Task.sleep(for: .milliseconds(Int(MotionTokens.Duration.feedback * 1000)))
            savePressed = false
            dismiss()
        }
    }
}

// MARK: - Step rail

private struct SetupStepRail: View {
    @Binding var selectedStep: ChakraStep

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DesignTokens.tightSpacing) {
                    ForEach(ChakraStep.allCases) { step in
                        stepChip(step: step)
                            .id(step)
                    }
                }
                .padding(.horizontal, DesignTokens.horizontalPadding)
            }
            .onChange(of: selectedStep) { _, step in
                withAnimation(A11y.animation(MotionTokens.Spring.gentle) ?? .default) {
                    proxy.scrollTo(step, anchor: .center)
                }
            }
            .onAppear {
                proxy.scrollTo(selectedStep, anchor: .center)
            }
        }
    }

    private func stepChip(step: ChakraStep) -> some View {
        let isSelected = selectedStep == step
        return Button {
            guard selectedStep != step else { return }
            HapticFeedback.light.play()
            withAnimation(A11y.animation(MotionTokens.Ease.feedback) ?? .default) {
                selectedStep = step
            }
        } label: {
            VStack(spacing: 4) {
                Circle()
                    .fill(step.color.opacity(isSelected ? 0.95 : 0.35))
                    .frame(width: isSelected ? 14 : 10, height: isSelected ? 14 : 10)
                Text("\(step.rawValue)")
                    .font(.caption2.weight(isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? DesignTokens.primaryTextOnDark : DesignTokens.secondaryTextOnDark.opacity(0.55))
            }
            .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
            .background(
                RoundedRectangle(cornerRadius: DesignTokens.cornerRadius)
                    .fill(isSelected ? step.color.opacity(0.15) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Step \(step.rawValue), \(step.headerPhrase)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}