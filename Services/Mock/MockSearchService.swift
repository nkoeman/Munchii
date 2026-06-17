import Foundation

final class MockSearchService: SearchServiceProtocol {
    private let feedService: FeedService

    init(feedService: FeedService = .shared) {
        self.feedService = feedService
    }

    func searchUsers(query: String, excluding currentUserID: User.ID?, limit: Int) async throws -> [User] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let users = Dictionary(grouping: feedService.feedPosts().map(\.author), by: \.id)
            .compactMap { $0.value.first }
            .filter { $0.id != currentUserID }

        guard !normalizedQuery.isEmpty else {
            return Array(users.prefix(limit))
        }

        return Array(
            users
                .filter {
                    $0.displayName.lowercased().contains(normalizedQuery)
                        || $0.displayUsername.lowercased().contains(normalizedQuery)
                        || $0.usernameBody.lowercased().contains(normalizedQuery)
                }
                .prefix(limit)
        )
    }

    func searchPosts(query: String, limit: Int) async throws -> [RecipePost] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !normalizedQuery.isEmpty else {
            return Array(feedService.feedPosts().prefix(limit))
        }

        return Array(
            feedService.feedPosts()
                .filter { post in
                    post.recipeTitle.lowercased().contains(normalizedQuery)
                        || post.ingredients.contains { $0.name.lowercased().contains(normalizedQuery) }
                }
                .prefix(limit)
        )
    }
}
