import SwiftUI

struct OnboardingFlowView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var usernameViewModel = OnboardingUsernameViewModel()
    @State private var currentStep = 0
    @State private var answers = OnboardingAnswers()
    @State private var isSaving = false
    @State private var saveMessage: String?

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.xl) {
                progressHeader

                Spacer(minLength: AppSpacing.md)

                stepContent
                    .id(currentStep)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))

                Spacer(minLength: AppSpacing.md)

                navigationControls
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.lg)
        }
        .animation(.easeInOut(duration: 0.2), value: currentStep)
        .task {
            usernameViewModel.configure(
                userService: appState.isDemoSession ? MockUserService() : services.userService,
                isDemoSession: appState.isDemoSession,
                currentUser: appState.currentUser,
                language: appState.selectedLanguage
            )
        }
        .onReceive(appState.$selectedLanguage) { language in
            usernameViewModel.updateLanguage(language)
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                Text(strings.onboardingStep(current: currentStep + 1, total: steps.count))
                    .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                Spacer()
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppColors.divider.opacity(0.75))

                    Capsule()
                        .fill(AppColors.primary)
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 6)
        }
    }

    private var stepContent: some View {
        let step = steps[currentStep]

        return AppCard(padding: AppSpacing.lg) {
            VStack(alignment: .leading, spacing: AppSpacing.xl) {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text(step.title)
                        .appText(AppTypography.largeTitle)

                    Text(step.subtitle)
                        .appText(AppTypography.body, color: AppColors.textSecondary)
                }

                switch step.kind {
                case .language:
                    languageStepContent
                case .username:
                    usernameStepContent
                case .favoriteCuisine, .cookingLevel, .kitchenStyle:
                    VStack(spacing: AppSpacing.sm) {
                        ForEach(step.options, id: \.self) { option in
                            SelectableOptionButton(
                                title: strings.onboardingOption(option),
                                isSelected: selectedAnswer(for: step) == option
                            ) {
                                setAnswer(option, for: step)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var languageStepContent: some View {
        VStack(spacing: AppSpacing.sm) {
            ForEach(AppLanguage.allCases) { language in
                Button {
                    saveMessage = nil
                    appState.setLanguage(language)
                } label: {
                    HStack(spacing: AppSpacing.sm) {
                        Text(language.displayName)
                            .appText(AppTypography.bodyEmphasis)

                        Spacer()

                        Image(systemName: appState.selectedLanguage == language ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(appState.selectedLanguage == language ? AppColors.primary : AppColors.divider)
                    }
                    .padding(.horizontal, AppSpacing.md)
                    .frame(minHeight: 56)
                    .background(AppColors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                            .stroke(
                                appState.selectedLanguage == language ? AppColors.primary.opacity(0.4) : AppColors.divider,
                                lineWidth: 1
                            )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(language.displayName)
                .accessibilityValue(appState.selectedLanguage == language ? strings.readLabel : strings.unreadLabel)
            }
        }
    }

    private var usernameStepContent: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack(spacing: AppSpacing.xs) {
                    Text("@")
                        .appText(AppTypography.bodyEmphasis, color: AppColors.textSecondary)

                    TextField(strings.usernamePlaceholder, text: usernameBinding)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .submitLabel(.done)
                        .font(AppTypography.body)
                        .foregroundStyle(AppColors.textPrimary)
                }
                .padding(.horizontal, AppSpacing.md)
                .frame(minHeight: 56)
                .background(AppColors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                        .stroke(usernameBorderColor, lineWidth: 1)
                }

                if let message = usernameViewModel.feedbackMessage {
                    HStack(spacing: AppSpacing.xs) {
                        Image(systemName: usernameFeedbackSymbol)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(usernameViewModel.feedbackColor)

                        Text(message)
                            .appText(AppTypography.caption, color: usernameViewModel.feedbackColor, lineSpacing: 1)
                    }
                }
            }

            Text(strings.usernameHint)
                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
        }
    }

    private var navigationControls: some View {
        VStack(spacing: AppSpacing.sm) {
            Button {
                if isFinalStep {
                    completeOnboarding()
                } else {
                    currentStep += 1
                }
            } label: {
                if isSaving {
                    ProgressView()
                        .tint(AppColors.background)
                } else {
                    Text(isFinalStep ? strings.onboardingEnter : strings.onboardingNext)
                }
            }
            .buttonStyle(AppPrimaryButtonStyle(isDisabled: !canContinue || isSaving))
            .disabled(!canContinue || isSaving)

            if let saveMessage {
                ValidationMessageView(message: saveMessage)
                    .transition(.opacity)
            }

            Button {
                if currentStep > 0 {
                    currentStep -= 1
                }
            } label: {
                Text(strings.onboardingBack)
            }
            .buttonStyle(AppSecondaryButtonStyle())
            .opacity(currentStep == 0 ? 0 : 1)
            .disabled(currentStep == 0 || isSaving)
        }
    }

    private var progress: CGFloat {
        CGFloat(currentStep + 1) / CGFloat(steps.count)
    }

    private var isFinalStep: Bool {
        currentStep == steps.count - 1
    }

    private var canContinue: Bool {
        switch steps[currentStep].kind {
        case .language:
            return true
        case .username:
            return usernameViewModel.canContinue
        case .favoriteCuisine, .cookingLevel, .kitchenStyle:
            return selectedAnswer(for: steps[currentStep]) != nil
        }
    }

    private func selectedAnswer(for step: OnboardingStep) -> String? {
        switch step.kind {
        case .language:
            return appState.selectedLanguage.rawValue
        case .username:
            return usernameViewModel.normalizedUsername.isEmpty ? nil : usernameViewModel.normalizedUsername
        case .favoriteCuisine:
            return answers.favoriteCuisine
        case .cookingLevel:
            return answers.cookingLevel
        case .kitchenStyle:
            return answers.kitchenStyle
        }
    }

    private func setAnswer(_ option: String, for step: OnboardingStep) {
        saveMessage = nil

        switch step.kind {
        case .language:
            if let language = AppLanguage(rawValue: option) {
                appState.setLanguage(language)
            }
        case .username:
            usernameViewModel.updateUsername(option)
        case .favoriteCuisine:
            answers.favoriteCuisine = option
        case .cookingLevel:
            answers.cookingLevel = option
        case .kitchenStyle:
            answers.kitchenStyle = option
        }
    }

    private func completeOnboarding() {
        guard !isSaving else { return }

        isSaving = true
        saveMessage = nil

        Task {
            do {
                try await appState.completeOnboarding(
                    answers,
                    publicUsername: usernameViewModel.normalizedUsername
                )
            } catch {
                saveMessage = strings.onboardingSaveError
            }

            isSaving = false
        }
    }

    private var usernameBinding: Binding<String> {
        Binding(
            get: { usernameViewModel.usernameInput },
            set: { usernameViewModel.updateUsername($0) }
        )
    }

    private var usernameBorderColor: Color {
        switch usernameViewModel.feedbackTone {
        case .positive:
            return AppColors.primary.opacity(0.45)
        case .negative:
            return AppColors.accentRed.opacity(0.45)
        case .neutral:
            return AppColors.divider
        }
    }

    private var usernameFeedbackSymbol: String {
        switch usernameViewModel.feedbackTone {
        case .positive:
            return "checkmark.circle.fill"
        case .negative:
            return "exclamationmark.circle"
        case .neutral:
            return "clock"
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var steps: [OnboardingStep] {
        OnboardingStep.all(for: strings)
    }
}

private struct OnboardingStep {
    enum Kind {
        case language
        case username
        case favoriteCuisine
        case cookingLevel
        case kitchenStyle
    }

    let kind: Kind
    let title: String
    let subtitle: String
    let options: [String]

    static func all(for strings: AppStrings) -> [OnboardingStep] {
        [
            OnboardingStep(
                kind: .language,
                title: strings.chooseLanguageTitle,
                subtitle: strings.chooseLanguageSubtitle,
                options: AppLanguage.allCases.map(\.rawValue)
            ),
            OnboardingStep(
                kind: .username,
                title: strings.chooseUsernameTitle,
                subtitle: strings.chooseUsernameSubtitle,
                options: []
            ),
            OnboardingStep(
                kind: .favoriteCuisine,
                title: strings.onboardingCuisineTitle,
                subtitle: strings.onboardingCuisineSubtitle,
                options: ["Italian", "Mediterranean", "Asian", "French", "Vegetarian"]
            ),
            OnboardingStep(
                kind: .cookingLevel,
                title: strings.onboardingCookingLevelTitle,
                subtitle: strings.onboardingCookingLevelSubtitle,
                options: ["Beginner", "Home Cook", "Advanced"]
            ),
            OnboardingStep(
                kind: .kitchenStyle,
                title: strings.onboardingKitchenStyleTitle,
                subtitle: strings.onboardingKitchenStyleSubtitle,
                options: ["Quick & Simple", "Elegant & Refined", "Rustic & Comforting", "Healthy & Fresh"]
            )
        ]
    }
}

struct OnboardingFlowView_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingFlowView()
            .environmentObject(AppState.previewLoggedIn)
            .environmentObject(AppServices.mock)
    }
}

@MainActor
private final class OnboardingUsernameViewModel: ObservableObject {
    enum FeedbackTone {
        case neutral
        case positive
        case negative
    }

    private enum AvailabilityState {
        case idle
        case checking
        case available
        case unavailable
        case failed
    }

    @Published private(set) var usernameInput = ""
    @Published private var availabilityState: AvailabilityState = .idle

    private var userService: UserServiceProtocol = MockUserService()
    private var currentUser: User?
    private var pendingCheckTask: Task<Void, Never>?
    private var language: AppLanguage = .english

    var normalizedUsername: String {
        let trimmed = usernameInput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
    }

    var canContinue: Bool {
        validationMessage == nil && availabilityState == .available
    }

    var feedbackMessage: String? {
        if let validationMessage {
            return validationMessage
        }

        switch availabilityState {
        case .idle:
            return nil
        case .checking:
            return AppStrings(language: language).usernameChecking
        case .available:
            return AppStrings(language: language).usernameAvailable
        case .unavailable:
            return AppStrings(language: language).usernameTaken
        case .failed:
            return AppStrings(language: language).usernameCheckFailed
        }
    }

    var feedbackTone: FeedbackTone {
        if validationMessage != nil {
            return .negative
        }

        switch availabilityState {
        case .available:
            return .positive
        case .unavailable, .failed:
            return .negative
        case .idle, .checking:
            return .neutral
        }
    }

    var feedbackColor: Color {
        switch feedbackTone {
        case .positive:
            return AppColors.primary
        case .negative:
            return AppColors.accent
        case .neutral:
            return AppColors.textSecondary
        }
    }

    func configure(userService: UserServiceProtocol, isDemoSession: Bool, currentUser: User?, language: AppLanguage) {
        self.userService = userService
        self.currentUser = currentUser
        self.language = language

        guard usernameInput.isEmpty else { return }

        if let existingPublicUsername = currentUser?.publicUsername {
            usernameInput = existingPublicUsername
        } else if isDemoSession, let currentUser {
            usernameInput = currentUser.usernameBody
        }

        scheduleAvailabilityCheck()
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func updateUsername(_ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let stripped = trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
        usernameInput = stripped.lowercased()
        availabilityState = .idle
        scheduleAvailabilityCheck()
    }

    private var validationMessage: String? {
        let strings = AppStrings(language: language)

        if normalizedUsername.isEmpty {
            return strings.usernameEmpty
        }

        if normalizedUsername.count < 3 {
            return strings.usernameTooShort
        }

        if normalizedUsername.count > 20 {
            return strings.usernameTooLong
        }

        let pattern = "^[a-z0-9_]+$"
        if normalizedUsername.range(of: pattern, options: .regularExpression) == nil {
            return strings.usernameInvalidCharacters
        }

        return nil
    }

    private func scheduleAvailabilityCheck() {
        pendingCheckTask?.cancel()

        guard validationMessage == nil else { return }

        let username = normalizedUsername
        pendingCheckTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            await self?.checkAvailability(for: username)
        }
    }

    private func checkAvailability(for username: String) async {
        guard username == normalizedUsername else { return }

        availabilityState = .checking

        do {
            let isAvailable = try await userService.isPublicUsernameAvailable(username, for: currentUser?.id)
            guard username == normalizedUsername else { return }
            availabilityState = isAvailable ? .available : .unavailable
        } catch {
            guard username == normalizedUsername else { return }
            availabilityState = .failed
        }
    }
}
