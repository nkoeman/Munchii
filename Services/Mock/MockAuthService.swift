import Foundation

final class MockAuthService: AuthServiceProtocol {
    private var signedInUser: User?

    func getCurrentSession() async throws -> AuthSession? {
        signedInUser.map {
            AuthSession(user: $0, provider: .demo, isNewUser: false, isDemo: true)
        }
    }

    @MainActor
    func signInWithApple() async throws -> AuthSession {
        try await signInMockProvider(.apple)
    }

    @MainActor
    func signInWithGoogle() async throws -> AuthSession {
        try await signInMockProvider(.google)
    }

    func signInWithEmail(email: String, password: String) async throws -> AuthSession {
        _ = email
        guard password.count >= 6 else {
            throw AuthServiceError.weakPassword
        }

        return try await signInMockProvider(.demo)
    }

    func createAccountWithEmail(email: String, password: String, displayName: String?) async throws -> AuthSession {
        _ = email
        _ = displayName
        guard password.count >= 6 else {
            throw AuthServiceError.weakPassword
        }

        return try await signInMockProvider(.demo)
    }

    func sendPasswordReset(email: String) async throws {
        _ = email
    }

    func signInDemo() async throws -> AuthSession {
        try await signInMockProvider(.demo)
    }

    private func signInMockProvider(_ provider: MockLoginProvider) async throws -> AuthSession {
        let user = provider.user
        signedInUser = user
        return AuthSession(user: user, provider: .demo, isNewUser: false, isDemo: true)
    }

    func signOut() throws {
        signedInUser = nil
    }
}
