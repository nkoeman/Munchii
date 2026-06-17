import Foundation

enum AuthProvider: String, Codable {
    case apple
    case google
    case email
    case demo
}

struct AuthSession {
    let user: User
    let provider: AuthProvider
    let isNewUser: Bool
    let isDemo: Bool
}

enum AuthServiceError: LocalizedError {
    case cancelled
    case unavailable
    case missingConfiguration
    case missingPresentationContext
    case invalidCredential
    case invalidEmail
    case userNotFound
    case wrongPassword
    case emailAlreadyInUse
    case weakPassword
    case networkError
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .cancelled:
            return "Sign-in was cancelled."
        case .unavailable:
            return "This sign-in option is not available yet."
        case .missingConfiguration:
            return "Sign-in is not fully configured."
        case .missingPresentationContext:
            return "Could not open the sign-in screen."
        case .invalidCredential:
            return "Could not verify your sign-in."
        case .invalidEmail:
            return "Enter a valid email address."
        case .userNotFound, .wrongPassword:
            return "We couldn't match that email and password."
        case .emailAlreadyInUse:
            return "That email address is already in use."
        case .weakPassword:
            return "Use at least 6 characters."
        case .networkError:
            return "Please check your connection and try again."
        case .underlying:
            return "Could not sign in right now. Please try again."
        }
    }
}
