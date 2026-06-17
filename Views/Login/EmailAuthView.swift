import SwiftUI

struct EmailAuthView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    @ObservedObject var viewModel: EmailAuthViewModel

    @MainActor
    init(viewModel: EmailAuthViewModel) {
        self.viewModel = viewModel
    }

    @MainActor
    init() {
        self.viewModel = EmailAuthViewModel()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.xl) {
                header
                modePicker
                formContent
                footerSwitch
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.lg)
        }
        .background(AppColors.background.ignoresSafeArea())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(viewModel.mode == .signIn ? strings.emailAuthSignInTitle : strings.emailAuthCreateTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(strings.genericDone) {
                    dismiss()
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            MunchiiTag(title: strings.appName, foreground: AppColors.primary, background: AppColors.greenSoft)

            Text(viewModel.mode == .signIn ? strings.emailAuthSignInTitle : strings.emailAuthCreateTitle)
                .appText(AppTypography.largeTitle)

            Text(strings.loginSubtitle)
                .appText(AppTypography.body, color: AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var modePicker: some View {
        Picker("", selection: Binding(
            get: { viewModel.mode },
            set: { viewModel.setMode($0) }
        )) {
            Text(strings.emailAuthSignInButton)
                .tag(EmailAuthMode.signIn)
            Text(strings.emailAuthCreateButton)
                .tag(EmailAuthMode.createAccount)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(strings.emailAuthModeLabel)
    }

    private var formContent: some View {
        VStack(spacing: AppSpacing.md) {
            if viewModel.mode == .createAccount {
                FormSectionCard(
                    title: strings.displayNameFieldTitle,
                    caption: strings.emailAuthDisplayNameHint
                ) {
                    TextField(strings.displayNameFieldTitle, text: $viewModel.displayName)
                        .textFieldStyle(AppTextFieldStyle())
                        .textInputAutocapitalization(.words)
                        .focused($focusedField, equals: .displayName)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .email
                        }
                        .accessibilityLabel(strings.displayNameFieldTitle)
                }
            }

            FormSectionCard(title: strings.emailFieldTitle) {
                TextField(strings.emailFieldTitle, text: $viewModel.email)
                    .textFieldStyle(AppTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .password
                    }
                    .accessibilityLabel(strings.emailFieldTitle)
            }

            FormSectionCard(title: strings.passwordFieldTitle) {
                SecureField(strings.passwordFieldTitle, text: $viewModel.password)
                    .textFieldStyle(AppTextFieldStyle())
                    .focused($focusedField, equals: .password)
                    .submitLabel(viewModel.mode == .createAccount ? .next : .go)
                    .onSubmit {
                        if viewModel.mode == .createAccount {
                            focusedField = .confirmPassword
                        } else {
                            submit()
                        }
                    }
                    .accessibilityLabel(strings.passwordFieldTitle)
            }

            if viewModel.mode == .createAccount {
                FormSectionCard(title: strings.confirmPasswordFieldTitle) {
                    SecureField(strings.confirmPasswordFieldTitle, text: $viewModel.confirmPassword)
                        .textFieldStyle(AppTextFieldStyle())
                        .focused($focusedField, equals: .confirmPassword)
                        .submitLabel(.go)
                        .onSubmit(submit)
                        .accessibilityLabel(strings.confirmPasswordFieldTitle)
                }
            }

            if let message = viewModel.message {
                ValidationMessageView(message: message, isSuccess: viewModel.isSuccessMessage)
            }

            if viewModel.mode == .signIn {
                Button(strings.forgotPassword) {
                    focusedField = nil
                    Task {
                        await viewModel.sendPasswordReset(using: appState)
                    }
                }
                .buttonStyle(.plain)
                .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)
                .frame(minHeight: 44)
                .accessibilityLabel(strings.forgotPassword)
            }

            Button {
                submit()
            } label: {
                if viewModel.isLoading {
                    HStack(spacing: AppSpacing.sm) {
                        ProgressView()
                            .tint(AppColors.background)
                        Text(viewModel.mode == .signIn ? strings.emailAuthLoadingSignIn : strings.emailAuthLoadingCreate)
                    }
                } else {
                    Text(viewModel.mode == .signIn ? strings.emailAuthSignInButton : strings.emailAuthCreateButton)
                }
            }
            .buttonStyle(AppPrimaryButtonStyle(isDisabled: viewModel.isLoading))
            .disabled(viewModel.isLoading)
        }
    }

    private var footerSwitch: some View {
        HStack(spacing: AppSpacing.xs) {
            Text(viewModel.mode == .signIn ? strings.newToPlated : strings.alreadyHaveAccount)
                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

            Button(viewModel.mode == .signIn ? strings.switchToCreate : strings.switchToSignIn) {
                withAnimation(.easeInOut(duration: 0.16)) {
                    viewModel.setMode(viewModel.mode == .signIn ? .createAccount : .signIn)
                }
            }
            .buttonStyle(.plain)
            .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)
            .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.top, AppSpacing.sm)
    }

    private func submit() {
        guard !viewModel.isLoading else { return }
        focusedField = nil

        Task {
            let didAuthenticate = await viewModel.submit(using: appState)
            if didAuthenticate {
                dismiss()
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private enum Field: Hashable {
        case displayName
        case email
        case password
        case confirmPassword
    }
}

struct EmailAuthView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                EmailAuthView(viewModel: EmailAuthViewModel(mode: .signIn))
            }
            .previewDisplayName("Sign In")

            NavigationStack {
                EmailAuthView(viewModel: EmailAuthViewModel(mode: .createAccount))
            }
            .previewDisplayName("Create Account")

            NavigationStack {
                EmailAuthView(viewModel: loadingPreviewViewModel)
            }
            .previewDisplayName("Loading")

            NavigationStack {
                EmailAuthView(viewModel: errorPreviewViewModel)
            }
            .previewDisplayName("Error")
        }
        .environmentObject(AppState.previewLoggedOut)
    }

    private static var loadingPreviewViewModel: EmailAuthViewModel {
        let viewModel = EmailAuthViewModel(mode: .signIn)
        viewModel.email = "cook@munchii.app"
        viewModel.isLoading = true
        return viewModel
    }

    private static var errorPreviewViewModel: EmailAuthViewModel {
        let viewModel = EmailAuthViewModel(mode: .createAccount)
        viewModel.message = "Use at least 6 characters"
        return viewModel
    }
}
