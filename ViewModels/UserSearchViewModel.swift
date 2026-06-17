import Foundation

final class UserSearchViewModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var users: [User] = []
    @Published private(set) var followingUserIDs: Set<User.ID> = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let limit = 30
    private var language: AppLanguage = .english

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    @MainActor
    func updateFollowingUserIDs(_ userIDs: [User.ID]) {
        followingUserIDs = Set(userIDs)
    }

    @MainActor
    func loadUsers(userService: UserServiceProtocol, currentUserID: User.ID?) async {
        guard let currentUserID else { return }

        isLoading = true
        errorMessage = nil

        do {
            let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)

            if trimmedQuery.isEmpty {
                users = try await userService.fetchSuggestedUsers(excluding: currentUserID, limit: limit)
            } else {
                users = try await userService.searchUsers(
                    matching: trimmedQuery,
                    excluding: currentUserID,
                    limit: limit
                )
            }
        } catch {
            users = []
            errorMessage = AppStrings(language: language).searchUsersError
        }

        isLoading = false
    }

    @MainActor
    func isFollowing(_ user: User) -> Bool {
        followingUserIDs.contains(user.id)
    }

    @MainActor
    func applyFollowState(_ following: Bool, for user: User) {
        if following {
            followingUserIDs.insert(user.id)
        } else {
            followingUserIDs.remove(user.id)
        }

        guard let index = users.firstIndex(where: { $0.id == user.id }) else { return }
        users[index] = users[index].updatedFollowerCounts(followerDelta: following ? 1 : -1)
    }
}

extension UserSearchViewModel {
    static var preview: UserSearchViewModel {
        let viewModel = UserSearchViewModel()
        viewModel.users = Array(FeedService.shared.feedPosts().map(\.author).prefix(4))
        return viewModel
    }
}
