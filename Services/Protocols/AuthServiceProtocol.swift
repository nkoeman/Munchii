import Foundation

protocol AuthServiceProtocol: AnyObject {
    func getCurrentSession() async throws -> AuthSession?
    @MainActor func signInWithApple() async throws -> AuthSession
    @MainActor func signInWithGoogle() async throws -> AuthSession
    func signInWithEmail(email: String, password: String) async throws -> AuthSession
    func createAccountWithEmail(email: String, password: String, displayName: String?) async throws -> AuthSession
    func sendPasswordReset(email: String) async throws
    func signInDemo() async throws -> AuthSession
    func signOut() throws
}
