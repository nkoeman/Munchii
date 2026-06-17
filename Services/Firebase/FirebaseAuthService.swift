import AuthenticationServices
import CryptoKit
import Foundation
import Security
import UIKit

#if canImport(FirebaseAuth)
import FirebaseAuth
#endif

#if canImport(FirebaseCore)
import FirebaseCore
#endif

#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

final class FirebaseAuthService: AuthServiceProtocol {
    private var appleCoordinator: AppleSignInCoordinator?

    func getCurrentSession() async throws -> AuthSession? {
        #if canImport(FirebaseAuth)
        guard let firebaseUser = Auth.auth().currentUser else { return nil }
        return makeSession(from: firebaseUser, provider: provider(from: firebaseUser), isNewUser: false)
        #else
        return nil
        #endif
    }

    @MainActor
    func signInWithApple() async throws -> AuthSession {
        #if canImport(FirebaseAuth)
        let rawNonce = try Self.randomNonceString()
        let hashedNonce = Self.sha256(rawNonce)

        return try await withCheckedThrowingContinuation { continuation in
            let request = ASAuthorizationAppleIDProvider().createRequest()
            request.requestedScopes = [.fullName, .email]
            request.nonce = hashedNonce

            let coordinator = AppleSignInCoordinator(rawNonce: rawNonce) { [weak self] result in
                self?.appleCoordinator = nil

                Task {
                    do {
                        let authorization = try result.get()
                        let session = try await self?.firebaseSession(from: authorization, rawNonce: rawNonce)
                        guard let session else {
                            continuation.resume(throwing: AuthServiceError.invalidCredential)
                            return
                        }
                        continuation.resume(returning: session)
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }

            appleCoordinator = coordinator

            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = coordinator
            controller.presentationContextProvider = coordinator
            controller.performRequests()
        }
        #else
        throw AuthServiceError.unavailable
        #endif
    }

    @MainActor
    func signInWithGoogle() async throws -> AuthSession {
        #if canImport(FirebaseAuth) && canImport(FirebaseCore) && canImport(GoogleSignIn)
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AuthServiceError.missingConfiguration
        }

        guard let presentingViewController = UIApplication.shared.platedTopViewController() else {
            throw AuthServiceError.missingPresentationContext
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presentingViewController)

            guard let idToken = result.user.idToken?.tokenString else {
                throw AuthServiceError.invalidCredential
            }

            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: result.user.accessToken.tokenString
            )
            let authResult = try await signIn(with: credential)

            return makeSession(
                from: authResult.user,
                provider: .google,
                isNewUser: authResult.additionalUserInfo?.isNewUser ?? false
            )
        } catch {
            throw mapAuthError(error)
        }
        #else
        throw AuthServiceError.unavailable
        #endif
    }

    func signInWithEmail(email: String, password: String) async throws -> AuthSession {
        #if canImport(FirebaseAuth)
        do {
            let authResult = try await signIn(withEmail: email, password: password)
            return makeSession(
                from: authResult.user,
                provider: .email,
                isNewUser: false
            )
        } catch {
            throw mapAuthError(error)
        }
        #else
        throw AuthServiceError.unavailable
        #endif
    }

    func createAccountWithEmail(email: String, password: String, displayName: String?) async throws -> AuthSession {
        #if canImport(FirebaseAuth)
        do {
            let authResult = try await createUser(withEmail: email, password: password)

            if let displayName, !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let changeRequest = authResult.user.createProfileChangeRequest()
                changeRequest.displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                try await apply(changeRequest)
            }

            let refreshedUser = Auth.auth().currentUser ?? authResult.user

            return makeSession(
                from: refreshedUser,
                provider: .email,
                isNewUser: true
            )
        } catch {
            throw mapAuthError(error)
        }
        #else
        throw AuthServiceError.unavailable
        #endif
    }

    func sendPasswordReset(email: String) async throws {
        #if canImport(FirebaseAuth)
        do {
            try await sendPasswordResetEmail(to: email)
        } catch {
            throw mapAuthError(error)
        }
        #else
        throw AuthServiceError.unavailable
        #endif
    }

    func signInDemo() async throws -> AuthSession {
        let user = MockDataService.shared.currentUser()
        return AuthSession(user: user, provider: .demo, isNewUser: false, isDemo: true)
    }

    func signOut() throws {
        #if canImport(GoogleSignIn)
        GIDSignIn.sharedInstance.signOut()
        #endif

        #if canImport(FirebaseAuth)
        try Auth.auth().signOut()
        #endif
    }

    #if canImport(FirebaseAuth)
    private func firebaseSession(
        from authorization: ASAuthorization,
        rawNonce: String
    ) async throws -> AuthSession {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let appleIDToken = appleIDCredential.identityToken,
              let idTokenString = String(data: appleIDToken, encoding: .utf8)
        else {
            throw AuthServiceError.invalidCredential
        }

        let credential = OAuthProvider.appleCredential(
            withIDToken: idTokenString,
            rawNonce: rawNonce,
            fullName: appleIDCredential.fullName
        )
        let authResult = try await signIn(with: credential)

        return makeSession(
            from: authResult.user,
            provider: .apple,
            isNewUser: authResult.additionalUserInfo?.isNewUser ?? false
        )
    }

    private func signIn(with credential: AuthCredential) async throws -> AuthDataResult {
        try await withCheckedThrowingContinuation { continuation in
            Auth.auth().signIn(with: credential) { result, error in
                if let error {
                    continuation.resume(throwing: self.mapAuthError(error))
                    return
                }

                guard let result else {
                    continuation.resume(throwing: AuthServiceError.invalidCredential)
                    return
                }

                continuation.resume(returning: result)
            }
        }
    }

    private func signIn(withEmail email: String, password: String) async throws -> AuthDataResult {
        try await withCheckedThrowingContinuation { continuation in
            Auth.auth().signIn(withEmail: email, password: password) { result, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let result else {
                    continuation.resume(throwing: AuthServiceError.invalidCredential)
                    return
                }

                continuation.resume(returning: result)
            }
        }
    }

    private func createUser(withEmail email: String, password: String) async throws -> AuthDataResult {
        try await withCheckedThrowingContinuation { continuation in
            Auth.auth().createUser(withEmail: email, password: password) { result, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let result else {
                    continuation.resume(throwing: AuthServiceError.invalidCredential)
                    return
                }

                continuation.resume(returning: result)
            }
        }
    }

    private func sendPasswordResetEmail(to email: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            Auth.auth().sendPasswordReset(withEmail: email) { error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: ())
            }
        }
    }

    private func apply(_ changeRequest: UserProfileChangeRequest) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            changeRequest.commitChanges { error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: ())
            }
        }
    }

    private func makeSession(
        from firebaseUser: FirebaseAuth.User,
        provider: AuthProvider,
        isNewUser: Bool
    ) -> AuthSession {
        let displayName = firebaseUser.displayName?.isEmpty == false
            ? firebaseUser.displayName ?? "Munchii User"
            : "Munchii User"

        let user = User(
            id: firebaseUser.uid,
            displayName: displayName,
            username: "@\(firebaseUser.uid.prefix(8))",
            preferredLanguage: AppLanguage.storedOrDeviceDefault(),
            email: firebaseUser.email,
            bio: "",
            avatarInitials: initials(from: displayName),
            profileImageURL: firebaseUser.photoURL?.absoluteString,
            authProvider: provider
        )

        return AuthSession(user: user, provider: provider, isNewUser: isNewUser, isDemo: false)
    }

    private func provider(from firebaseUser: FirebaseAuth.User) -> AuthProvider {
        if firebaseUser.providerData.contains(where: { $0.providerID == "google.com" }) {
            return .google
        }

        if firebaseUser.providerData.contains(where: { $0.providerID == "apple.com" }) {
            return .apple
        }

        if firebaseUser.providerData.contains(where: { $0.providerID == "password" }) {
            return .email
        }

        return .google
    }
    #endif

    private func mapAuthError(_ error: Error) -> AuthServiceError {
        let nsError = error as NSError

        if nsError.domain == ASAuthorizationError.errorDomain,
           nsError.code == ASAuthorizationError.canceled.rawValue {
            return .cancelled
        }

        if nsError.domain.lowercased().contains("gidsignin"),
           nsError.code == -5 {
            return .cancelled
        }

        #if canImport(FirebaseAuth)
        if let authCode = AuthErrorCode(rawValue: nsError.code) {
            switch authCode {
            case .invalidEmail:
                return .invalidEmail
            case .wrongPassword:
                return .wrongPassword
            case .invalidCredential:
                return .invalidCredential
            case .userNotFound:
                return .userNotFound
            case .emailAlreadyInUse:
                return .emailAlreadyInUse
            case .weakPassword:
                return .weakPassword
            case .networkError:
                return .networkError
            default:
                break
            }
        }
        #endif

        return .underlying(error)
    }

    private func initials(from name: String) -> String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let value = parts.map(String.init).joined().uppercased()
        return value.isEmpty ? "PU" : value
    }

    private static func randomNonceString(length: Int = 32) throws -> String {
        precondition(length > 0)
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            var randomBytes = [UInt8](repeating: 0, count: 16)
            let errorCode = SecRandomCopyBytes(kSecRandomDefault, randomBytes.count, &randomBytes)

            guard errorCode == errSecSuccess else {
                throw AuthServiceError.missingConfiguration
            }

            randomBytes.forEach { randomByte in
                if remainingLength == 0 { return }

                if randomByte < charset.count {
                    result.append(charset[Int(randomByte)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }

    private static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.map { String(format: "%02x", $0) }.joined()
    }
}

private final class AppleSignInCoordinator: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    let rawNonce: String
    let completion: (Result<ASAuthorization, Error>) -> Void

    init(
        rawNonce: String,
        completion: @escaping (Result<ASAuthorization, Error>) -> Void
    ) {
        self.rawNonce = rawNonce
        self.completion = completion
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        completion(.success(authorization))
    }

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        completion(.failure(error))
    }
}

private extension UIApplication {
    func platedTopViewController(
        base: UIViewController? = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
    ) -> UIViewController? {
        if let navigationController = base as? UINavigationController {
            return platedTopViewController(base: navigationController.visibleViewController)
        }

        if let tabBarController = base as? UITabBarController,
           let selectedViewController = tabBarController.selectedViewController {
            return platedTopViewController(base: selectedViewController)
        }

        if let presentedViewController = base?.presentedViewController {
            return platedTopViewController(base: presentedViewController)
        }

        return base
    }
}
