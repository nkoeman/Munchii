import Foundation

final class MockUserService: UserServiceProtocol {
    private var usersByID: [User.ID: User]
    private var followingByUserID: [User.ID: Set<User.ID>] = [:]
    private let reservedUsernames: Set<String> = ["plated", "admin", "sophia"]

    init(seedUsers: [User] = []) {
        let feedUsers = FeedService.shared.feedPosts().map(\.author)
        let users = seedUsers.isEmpty ? [MockDataService.shared.currentUser()] + feedUsers : seedUsers
        usersByID = users.reduce(into: [:]) { partialResult, user in
            partialResult[user.id] = user
        }
    }

    func fetchUser(id: User.ID) async throws -> User? {
        usersByID[id]
    }

    func fetchSuggestedUsers(excluding userID: User.ID, limit: Int) async throws -> [User] {
        Array(
            usersByID.values
                .filter { $0.id != userID }
                .sorted { $0.displayName < $1.displayName }
                .prefix(limit)
        )
    }

    func searchUsers(matching query: String, excluding userID: User.ID, limit: Int) async throws -> [User] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !normalizedQuery.isEmpty else {
            return try await fetchSuggestedUsers(excluding: userID, limit: limit)
        }

        return Array(
            usersByID.values
                .filter { user in
                    user.id != userID
                        && (
                            user.displayName.lowercased().contains(normalizedQuery)
                            || user.displayUsername.lowercased().contains(normalizedQuery)
                            || user.usernameBody.lowercased().contains(normalizedQuery)
                        )
                }
                .sorted { $0.displayName < $1.displayName }
                .prefix(limit)
        )
    }

    func createUserIfNeeded(_ user: User) async throws -> User {
        if let existingUser = usersByID[user.id] {
            return existingUser
        }

        usersByID[user.id] = user
        return user
    }

    func isPublicUsernameAvailable(_ username: String, for userID: User.ID?) async throws -> Bool {
        let normalized = normalize(username)
        guard !normalized.isEmpty else { return false }

        if reservedUsernames.contains(normalized), ownerID(for: normalized) != userID {
            return false
        }

        guard let ownerID = ownerID(for: normalized) else {
            return true
        }

        return ownerID == userID
    }

    func claimPublicUsername(_ username: String, for user: User) async throws -> User {
        let normalized = normalize(username)
        guard !normalized.isEmpty else {
            throw PublicUsernameError.invalid
        }

        guard try await isPublicUsernameAvailable(normalized, for: user.id) else {
            throw PublicUsernameError.unavailable
        }

        let updatedUser = user.updatedPublicUsername(normalized)
        usersByID[user.id] = updatedUser
        return updatedUser
    }

    func updateUserProfile(_ user: User, displayName: String, bio: String) async throws -> User {
        let updatedUser = user.updated(displayName: displayName, bio: bio)
        usersByID[user.id] = updatedUser
        return updatedUser
    }

    func updatePreferredLanguage(_ language: AppLanguage, for user: User) async throws -> User {
        let updatedUser = user.updatedPreferredLanguage(language)
        usersByID[user.id] = updatedUser
        return updatedUser
    }

    func setOnboardingCompleted(_ completed: Bool, for user: User) async throws -> User {
        let updatedUser = user.withOnboardingCompleted(completed)
        usersByID[user.id] = updatedUser
        return updatedUser
    }

    func followUser(currentUserID: User.ID, targetUserID: User.ID) async throws {
        guard currentUserID != targetUserID else { return }
        var following = followingByUserID[currentUserID, default: []]
        guard !following.contains(targetUserID) else { return }

        following.insert(targetUserID)
        followingByUserID[currentUserID] = following
        usersByID[currentUserID] = usersByID[currentUserID]?.updatedFollowerCounts(followingDelta: 1)
        usersByID[targetUserID] = usersByID[targetUserID]?.updatedFollowerCounts(followerDelta: 1)
    }

    func unfollowUser(currentUserID: User.ID, targetUserID: User.ID) async throws {
        var following = followingByUserID[currentUserID, default: []]
        guard following.contains(targetUserID) else { return }

        following.remove(targetUserID)
        followingByUserID[currentUserID] = following
        usersByID[currentUserID] = usersByID[currentUserID]?.updatedFollowerCounts(followingDelta: -1)
        usersByID[targetUserID] = usersByID[targetUserID]?.updatedFollowerCounts(followerDelta: -1)
    }

    func isFollowing(currentUserID: User.ID, targetUserID: User.ID) async throws -> Bool {
        followingByUserID[currentUserID, default: []].contains(targetUserID)
    }

    func fetchFollowers(userID: User.ID) async throws -> [User.ID] {
        followingByUserID
            .filter { $0.value.contains(userID) }
            .map(\.key)
    }

    func fetchFollowing(userID: User.ID) async throws -> [User.ID] {
        Array(followingByUserID[userID, default: []])
    }

    func fetchFollowerCount(userID: User.ID) async throws -> Int {
        usersByID[userID]?.followerCount ?? 0
    }

    func fetchFollowingCount(userID: User.ID) async throws -> Int {
        usersByID[userID]?.followingCount ?? 0
    }

    private func ownerID(for username: String) -> User.ID? {
        usersByID.values.first {
            $0.publicUsernameLowercase == username || $0.usernameBody.lowercased() == username
        }?.id
    }

    private func normalize(_ username: String) -> String {
        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
    }
}
