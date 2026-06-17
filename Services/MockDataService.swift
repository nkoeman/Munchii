import Foundation

final class MockDataService {
    static let shared = MockDataService()

    private let current = User(
        displayName: "Niels Koeman",
        username: "@nielskoeman",
        publicUsername: "nielskoeman",
        preferredLanguage: .english,
        bio: "Weekend cook, market wanderer, and collector of small seasonal rituals.",
        avatarInitials: "NK",
        postCount: 18,
        followerCount: 284,
        followingCount: 96
    )

    private init() {}

    func currentUser() -> User {
        current
    }

    func feedPosts() -> [RecipePost] {
        FeedService.shared.feedPosts()
    }
}
