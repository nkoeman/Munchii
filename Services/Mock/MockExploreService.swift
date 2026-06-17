import Foundation

final class MockExploreService: ExploreServiceProtocol {
    private let feedService: FeedService

    init(feedService: FeedService = .shared) {
        self.feedService = feedService
    }

    func fetchExplorePosts(limit: Int) async throws -> [RecipePost] {
        Array(feedService.feedPosts().prefix(limit))
    }

    func fetchTrendingPosts(limit: Int) async throws -> [RecipePost] {
        Array(
            feedService.feedPosts()
                .sorted { lhs, rhs in
                    if lhs.likeCount == rhs.likeCount {
                        return lhs.createdAt > rhs.createdAt
                    }

                    return lhs.likeCount > rhs.likeCount
                }
                .prefix(limit)
        )
    }
}
