import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showsEmailAuth = false
    @State private var isAuthenticating: Bool
    @State private var authMessage: String?

    init(isAuthenticating: Bool = false, authMessage: String? = nil) {
        _isAuthenticating = State(initialValue: isAuthenticating)
        _authMessage = State(initialValue: authMessage)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.xxl) {
                Spacer(minLength: AppSpacing.xxl)

                VStack(spacing: AppSpacing.lg) {
                    brandMark

                    VStack(spacing: AppSpacing.sm) {
                        Text(strings.appName)
                            .appText(AppTypography.hero)

                        Text(strings.loginSubtitle)
                            .appText(AppTypography.body, color: AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, AppSpacing.lg)
                    }
                }

                AppCard(padding: AppSpacing.lg) {
                    VStack(spacing: AppSpacing.sm) {
                        appleButton
                        googleButton
                        emailButton

                        Button {
                            authenticate {
                                try await appState.loginAsDemoUser()
                            }
                        } label: {
                            HStack(spacing: AppSpacing.xs) {
                                if isAuthenticating {
                                    ProgressView()
                                        .tint(AppColors.primary)
                                } else {
                                    Image(systemName: "person.crop.circle")
                                    Text(strings.continueAsDemo)
                                }
                            }
                            .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .disabled(isAuthenticating)
                        .opacity(isAuthenticating ? 0.65 : 1)

                        if let authMessage {
                            ValidationMessageView(message: authMessage)
                                .transition(.opacity)
                        }

                        Text(strings.loginDisclaimer)
                            .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                            .multilineTextAlignment(.center)
                            .padding(.top, AppSpacing.xs)
                    }
                }
                .padding(.horizontal, AppSpacing.xs)
                .animation(.easeInOut(duration: 0.18), value: authMessage)

                Spacer(minLength: AppSpacing.xxl)
            }
            .padding(.horizontal, AppSpacing.md)
        }
        .sheet(isPresented: $showsEmailAuth) {
            NavigationStack {
                EmailAuthView()
            }
            .environmentObject(appState)
        }
    }

    private var brandMark: some View {
        StoryRing(size: 118) {
            ZStack {
                Circle()
                    .fill(AppColors.greenSoft)

                Image(systemName: "fork.knife")
                    .font(.system(size: 30, weight: .regular))
                    .foregroundStyle(AppColors.primary)
            }
        }
        .accessibilityHidden(true)
    }

    private var appleButton: some View {
        Button {
            authenticate {
                try await appState.signInWithApple()
            }
        } label: {
            authRowLabel(title: strings.continueWithApple, systemImage: "apple.logo", foreground: .white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isAuthenticating)
        .opacity(isAuthenticating ? 0.65 : 1)
    }

    private var googleButton: some View {
        Button {
            authenticate {
                try await appState.signInWithGoogle()
            }
        } label: {
            authRowLabel(title: strings.continueWithGoogle, systemImage: "g.circle", foreground: AppColors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.white)
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isAuthenticating)
        .opacity(isAuthenticating ? 0.65 : 1)
    }

    private var emailButton: some View {
        Button {
            showsEmailAuth = true
        } label: {
            authRowLabel(title: strings.continueWithEmail, systemImage: "envelope", foreground: .white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(AppColors.primary)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isAuthenticating)
        .opacity(isAuthenticating ? 0.65 : 1)
    }

    private func authRowLabel(title: String, systemImage: String, foreground: Color) -> some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .medium))

            Text(title)
                .font(AppTypography.bodyEmphasis)
        }
        .foregroundStyle(foreground)
        .frame(maxWidth: .infinity)
    }

    private func authenticate(_ action: @escaping () async throws -> Void) {
        guard !isAuthenticating else { return }

        isAuthenticating = true
        authMessage = nil

        Task {
            do {
                try await action()
            } catch {
                logAuthenticationError(error)
                authMessage = friendlyMessage(for: error)
            }

            isAuthenticating = false
        }
    }

    private func friendlyMessage(for error: Error) -> String {
        if let authError = error as? AuthServiceError {
            return strings.authMessage(for: authError)
        }

        return strings.authFallbackError
    }

    private func logAuthenticationError(_ error: Error) {
        if let authError = error as? AuthServiceError {
            if case let .underlying(underlyingError) = authError {
                print("Munchii auth underlying error:", underlyingError)
            } else {
                print("Munchii auth error:", authError)
            }
            return
        }

        print("Munchii auth error:", error)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            LoginView()
                .previewDisplayName("Default")

            LoginView(isAuthenticating: true)
                .previewDisplayName("Loading")

            LoginView(authMessage: "Could not sign in right now. Please try again.")
                .previewDisplayName("Error")
        }
        .environmentObject(AppState.previewLoggedOut)
    }
}
