import Foundation

struct User: Identifiable, Equatable, Codable {
    let id: String
    let displayName: String
    let username: String
    let publicUsername: String?
    let publicUsernameLowercase: String?
    let preferredLanguage: AppLanguage?
    let email: String?
    let bio: String
    let avatarInitials: String
    let avatarPlaceholderIdentifier: String
    let profileImageURL: String?
    let authProvider: AuthProvider?
    let hasCompletedOnboarding: Bool
    let createdAt: Date?
    let postCount: Int
    let followerCount: Int
    let followingCount: Int

    init(
        id: String = UUID().uuidString,
        displayName: String,
        username: String,
        publicUsername: String? = nil,
        publicUsernameLowercase: String? = nil,
        preferredLanguage: AppLanguage? = nil,
        email: String? = nil,
        bio: String,
        avatarInitials: String,
        avatarPlaceholderIdentifier: String? = nil,
        profileImageURL: String? = nil,
        authProvider: AuthProvider? = nil,
        hasCompletedOnboarding: Bool = false,
        createdAt: Date? = nil,
        postCount: Int = 0,
        followerCount: Int = 0,
        followingCount: Int = 0
    ) {
        self.id = id
        self.displayName = displayName
        self.username = username
        self.publicUsername = Self.normalizedPublicUsername(publicUsername)
        self.publicUsernameLowercase = publicUsernameLowercase ?? Self.normalizedPublicUsername(publicUsername)
        self.preferredLanguage = preferredLanguage
        self.email = email
        self.bio = bio
        self.avatarInitials = avatarInitials
        self.avatarPlaceholderIdentifier = avatarPlaceholderIdentifier ?? avatarInitials
        self.profileImageURL = profileImageURL
        self.authProvider = authProvider
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = createdAt
        self.postCount = postCount
        self.followerCount = followerCount
        self.followingCount = followingCount
    }

    var usernameBody: String {
        if let publicUsername, !publicUsername.isEmpty {
            return publicUsername
        }

        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
    }

    var displayUsername: String {
        let body = usernameBody
        return body.isEmpty ? "@munchii" : "@\(body)"
    }

    func updated(displayName: String, bio: String) -> User {
        User(
            id: id,
            displayName: displayName,
            username: username,
            publicUsername: publicUsername,
            publicUsernameLowercase: publicUsernameLowercase,
            preferredLanguage: preferredLanguage,
            email: email,
            bio: bio,
            avatarInitials: initials(from: displayName),
            avatarPlaceholderIdentifier: avatarPlaceholderIdentifier,
            profileImageURL: profileImageURL,
            authProvider: authProvider,
            hasCompletedOnboarding: hasCompletedOnboarding,
            createdAt: createdAt,
            postCount: postCount,
            followerCount: followerCount,
            followingCount: followingCount
        )
    }

    func withOnboardingCompleted(_ completed: Bool) -> User {
        User(
            id: id,
            displayName: displayName,
            username: username,
            publicUsername: publicUsername,
            publicUsernameLowercase: publicUsernameLowercase,
            preferredLanguage: preferredLanguage,
            email: email,
            bio: bio,
            avatarInitials: avatarInitials,
            avatarPlaceholderIdentifier: avatarPlaceholderIdentifier,
            profileImageURL: profileImageURL,
            authProvider: authProvider,
            hasCompletedOnboarding: completed,
            createdAt: createdAt,
            postCount: postCount,
            followerCount: followerCount,
            followingCount: followingCount
        )
    }

    func updatedFollowerCounts(followerDelta: Int = 0, followingDelta: Int = 0) -> User {
        User(
            id: id,
            displayName: displayName,
            username: username,
            publicUsername: publicUsername,
            publicUsernameLowercase: publicUsernameLowercase,
            preferredLanguage: preferredLanguage,
            email: email,
            bio: bio,
            avatarInitials: avatarInitials,
            avatarPlaceholderIdentifier: avatarPlaceholderIdentifier,
            profileImageURL: profileImageURL,
            authProvider: authProvider,
            hasCompletedOnboarding: hasCompletedOnboarding,
            createdAt: createdAt,
            postCount: postCount,
            followerCount: max(0, followerCount + followerDelta),
            followingCount: max(0, followingCount + followingDelta)
        )
    }

    func updatedPublicUsername(_ username: String) -> User {
        let normalized = Self.normalizedPublicUsername(username)

        return User(
            id: id,
            displayName: displayName,
            username: self.username,
            publicUsername: normalized,
            publicUsernameLowercase: normalized,
            preferredLanguage: preferredLanguage,
            email: email,
            bio: bio,
            avatarInitials: avatarInitials,
            avatarPlaceholderIdentifier: avatarPlaceholderIdentifier,
            profileImageURL: profileImageURL,
            authProvider: authProvider,
            hasCompletedOnboarding: hasCompletedOnboarding,
            createdAt: createdAt,
            postCount: postCount,
            followerCount: followerCount,
            followingCount: followingCount
        )
    }

    private func initials(from name: String) -> String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let value = parts.map(String.init).joined().uppercased()
        return value.isEmpty ? avatarInitials : value
    }

    private static func normalizedPublicUsername(_ value: String?) -> String? {
        guard let value else { return nil }

        let trimmed = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let stripped = trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed

        return stripped.isEmpty ? nil : stripped
    }

    func updatedPreferredLanguage(_ language: AppLanguage) -> User {
        User(
            id: id,
            displayName: displayName,
            username: username,
            publicUsername: publicUsername,
            publicUsernameLowercase: publicUsernameLowercase,
            preferredLanguage: language,
            email: email,
            bio: bio,
            avatarInitials: avatarInitials,
            avatarPlaceholderIdentifier: avatarPlaceholderIdentifier,
            profileImageURL: profileImageURL,
            authProvider: authProvider,
            hasCompletedOnboarding: hasCompletedOnboarding,
            createdAt: createdAt,
            postCount: postCount,
            followerCount: followerCount,
            followingCount: followingCount
        )
    }
}
