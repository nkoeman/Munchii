import Foundation

enum EmailAuthMode: String, CaseIterable, Identifiable {
    case signIn
    case createAccount

    var id: String { rawValue }
}

@MainActor
final class EmailAuthViewModel: ObservableObject {
    @Published var mode: EmailAuthMode
    @Published var displayName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var isLoading = false
    @Published var message: String?
    @Published var isSuccessMessage = false

    init(mode: EmailAuthMode = .signIn) {
        self.mode = mode
    }

    var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    func setMode(_ mode: EmailAuthMode) {
        guard self.mode != mode else { return }
        self.mode = mode
        clearFeedback()
    }

    func submit(using appState: AppState) async -> Bool {
        clearFeedback()

        let strings = AppStrings(language: appState.selectedLanguage)

        if let validationError = validationMessage(strings: strings) {
            message = validationError
            isSuccessMessage = false
            return false
        }

        isLoading = true
        defer { isLoading = false }

        do {
            switch mode {
            case .signIn:
                try await appState.signInWithEmail(
                    email: normalizedEmail,
                    password: password
                )
            case .createAccount:
                let cleanedDisplayName = cleanedOptionalDisplayName
                try await appState.createAccountWithEmail(
                    email: normalizedEmail,
                    password: password,
                    displayName: cleanedDisplayName
                )
            }

            return true
        } catch let authError as AuthServiceError {
            message = strings.authMessage(for: authError)
            isSuccessMessage = false
            return false
        } catch {
            message = strings.authFallbackError
            isSuccessMessage = false
            return false
        }
    }

    func sendPasswordReset(using appState: AppState) async {
        clearFeedback()

        let strings = AppStrings(language: appState.selectedLanguage)

        if normalizedEmail.isEmpty {
            message = strings.emailValidationEmpty
            isSuccessMessage = false
            return
        }

        if !isValidEmail(normalizedEmail) {
            message = strings.emailValidationInvalid
            isSuccessMessage = false
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await appState.sendPasswordReset(email: normalizedEmail)
            message = strings.forgotPasswordSuccess
            isSuccessMessage = true
        } catch let authError as AuthServiceError {
            message = strings.authMessage(for: authError)
            isSuccessMessage = false
        } catch {
            message = strings.authFallbackError
            isSuccessMessage = false
        }
    }

    func clearFeedback() {
        message = nil
        isSuccessMessage = false
    }

    private var cleanedOptionalDisplayName: String? {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func validationMessage(strings: AppStrings) -> String? {
        if normalizedEmail.isEmpty {
            return strings.emailValidationEmpty
        }

        if !isValidEmail(normalizedEmail) {
            return strings.emailValidationInvalid
        }

        if password.isEmpty {
            return strings.passwordValidationEmpty
        }

        if password.count < 6 {
            return strings.passwordValidationShort
        }

        if mode == .createAccount {
            if confirmPassword.isEmpty {
                return strings.confirmPasswordValidationEmpty
            }

            if confirmPassword != password {
                return strings.confirmPasswordValidationMismatch
            }
        }

        return nil
    }

    private func isValidEmail(_ value: String) -> Bool {
        let pattern = #"^[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}$"#
        return value.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
