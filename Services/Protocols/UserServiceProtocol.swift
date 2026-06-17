import Foundation

protocol UserServiceProtocol: AnyObject {
    func fetchUser(id: User.ID) async throws -> User?
    func fetchSuggestedUsers(excluding userID: User.ID, limit: Int) async throws -> [User]
    func searchUsers(matching query: String, excluding userID: User.ID, limit: Int) async throws -> [User]
    func createUserIfNeeded(_ user: User) async throws -> User
    func isPublicUsernameAvailable(_ username: String, for userID: User.ID?) async throws -> Bool
    func claimPublicUsername(_ username: String, for user: User) async throws -> User
    func updateUserProfile(_ user: User, displayName: String, bio: String) async throws -> User
    func updatePreferredLanguage(_ language: AppLanguage, for user: User) async throws -> User
    func setOnboardingCompleted(_ completed: Bool, for user: User) async throws -> User
    func followUser(currentUserID: User.ID, targetUserID: User.ID) async throws
    func unfollowUser(currentUserID: User.ID, targetUserID: User.ID) async throws
    func isFollowing(currentUserID: User.ID, targetUserID: User.ID) async throws -> Bool
    func fetchFollowers(userID: User.ID) async throws -> [User.ID]
    func fetchFollowing(userID: User.ID) async throws -> [User.ID]
    func fetchFollowerCount(userID: User.ID) async throws -> Int
    func fetchFollowingCount(userID: User.ID) async throws -> Int
}

enum PublicUsernameError: LocalizedError {
    case unavailable
    case invalid

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "That username is already taken."
        case .invalid:
            return "Choose a username to continue."
        }
    }
}
