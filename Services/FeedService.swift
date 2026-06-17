import Foundation
import Combine

final class FeedService: ObservableObject, PostServiceProtocol {
    static let shared = FeedService()

    @Published private(set) var posts: [RecipePost]
    private var commentsByPostID: [RecipePost.ID: [Comment]] = [:]

    private init() {
        posts = Self.makeMockPosts(currentUser: MockDataService.shared.currentUser())
    }

    var postsPublisher: AnyPublisher<[RecipePost], Never> {
        $posts.eraseToAnyPublisher()
    }

    func fetchFeedPosts() -> [RecipePost] {
        feedPosts()
    }

    func fetchFeedPosts(limit: Int) async throws -> [RecipePost] {
        Array(feedPosts().prefix(limit))
    }

    func fetchFeedPosts(forUserIDs userIDs: [User.ID], limit: Int) async throws -> [RecipePost] {
        let allowedUserIDs = Set(userIDs)
        return Array(
            feedPosts()
                .filter { allowedUserIDs.contains($0.author.id) }
                .prefix(limit)
        )
    }

    func fetchGlobalPosts(limit: Int) async throws -> [RecipePost] {
        Array(feedPosts().prefix(limit))
    }

    func fetchExplorePosts(followingUserIDs: [User.ID], currentUserID: User.ID?, limit: Int) async throws -> [RecipePost] {
        let followedAndOwnIDs = Array(Set(followingUserIDs + [currentUserID].compactMap { $0 }))
        let followedPosts = try await fetchFeedPosts(forUserIDs: followedAndOwnIDs, limit: limit)
        let globalPosts = try await fetchGlobalPosts(limit: limit)

        return mergedPosts(followedPosts + globalPosts, limit: limit)
            .filter { post in
                guard let currentUserID else { return true }
                return !post.isOwned(by: currentUserID)
            }
    }

    func feedPosts() -> [RecipePost] {
        posts
    }

    func fetchPosts(forUserID userID: User.ID) -> [RecipePost] {
        posts(for: userID)
    }

    func fetchPosts(forUserID userID: User.ID, limit: Int) async throws -> [RecipePost] {
        Array(posts(for: userID).prefix(limit))
    }

    func fetchPost(postID: RecipePost.ID) async throws -> RecipePost? {
        posts.first(where: { $0.id == postID })
    }

    func posts(for authorID: User.ID) -> [RecipePost] {
        posts
            .filter { $0.author.id == authorID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func createPost(_ post: RecipePost) {
        addPost(post)
    }

    func savePost(_ post: RecipePost) async throws -> RecipePost {
        addPost(post)
        return post
    }

    func deletePost(_ post: RecipePost, actingUserID: User.ID) async throws {
        guard post.author.id == actingUserID else {
            throw PostDeletionError.unauthorized
        }

        posts.removeAll { $0.id == post.id }
        commentsByPostID.removeValue(forKey: post.id)
    }

    func addPost(_ post: RecipePost) {
        posts.insert(post, at: 0)
    }

    func updateAuthor(_ user: User) {
        var updatedPosts = posts

        for index in updatedPosts.indices where updatedPosts[index].author.id == user.id {
            updatedPosts[index].author = user
        }

        posts = updatedPosts
    }

    @discardableResult
    func toggleLike(for postID: RecipePost.ID) -> RecipePost? {
        guard let index = posts.firstIndex(where: { $0.id == postID }) else { return nil }

        posts[index].isLikedByCurrentUser.toggle()

        if posts[index].isLikedByCurrentUser {
            posts[index].likeCount += 1
        } else {
            posts[index].likeCount = max(0, posts[index].likeCount - 1)
        }

        return posts[index]
    }

    @discardableResult
    func toggleLike(postID: RecipePost.ID, userID: User.ID) async throws -> RecipePost? {
        toggleLike(for: postID)
    }

    @discardableResult
    func toggleLike(postID: RecipePost.ID, user: User) async throws -> RecipePost? {
        toggleLike(for: postID)
    }

    func isPostLikedByUser(postID: RecipePost.ID, userID: User.ID) async throws -> Bool {
        posts.first(where: { $0.id == postID })?.isLikedByCurrentUser ?? false
    }

    func fetchComments(postID: RecipePost.ID, limit: Int) async throws -> [Comment] {
        Array((commentsByPostID[postID] ?? []).sorted { $0.createdAt < $1.createdAt }.prefix(limit))
    }

    func addComment(postID: RecipePost.ID, text: String, author: User) async throws -> Comment {
        let comment = Comment(
            postID: postID,
            userID: author.id,
            userDisplayName: author.displayName,
            text: text
        )

        commentsByPostID[postID, default: []].append(comment)

        if let index = posts.firstIndex(where: { $0.id == postID }) {
            posts[index].commentCount += 1
        }

        return comment
    }

    private static func makeMockPosts(currentUser: User) -> [RecipePost] {
        let authors = [
            User(
                displayName: "Mara Vos",
                username: "@maravos",
                publicUsername: "maravos",
                bio: "Vegetable-forward cooking from a small Amsterdam kitchen.",
                avatarInitials: "MV",
                postCount: 42,
                followerCount: 1280,
                followingCount: 214
            ),
            User(
                displayName: "Julien Moreau",
                username: "@juliencooks",
                publicUsername: "juliencooks",
                bio: "Quiet dinners, bright sauces, and bread worth waiting for.",
                avatarInitials: "JM",
                postCount: 31,
                followerCount: 802,
                followingCount: 143
            ),
            User(
                displayName: "Sofia Lind",
                username: "@sofiatable",
                publicUsername: "sofiatable",
                bio: "Nordic pantry notes and simple cakes for slow afternoons.",
                avatarInitials: "SL",
                postCount: 27,
                followerCount: 619,
                followingCount: 188
            ),
            User(
                displayName: "Anika Reed",
                username: "@anikaskitchen",
                publicUsername: "anikaskitchen",
                bio: "Seasonal suppers and calm weeknight rituals.",
                avatarInitials: "AR",
                postCount: 36,
                followerCount: 934,
                followingCount: 176
            )
        ]

        let lemonCreamPost = RecipePost(
                id: "mock-charred-broccolini",
                author: authors[0],
                recipeTitle: "Charred Broccolini with Lemon Cream",
                images: ["garden", "citrus"],
                ingredients: [
                    Ingredient(name: "Broccolini", amount: "2 bunches"),
                    Ingredient(name: "Creme fraiche", amount: "3 tbsp"),
                    Ingredient(name: "Lemon", amount: "1"),
                    Ingredient(name: "Pumpkin seeds", amount: "2 tbsp")
                ],
                stepsPreview: "Char the greens until tender, spoon over lemon cream, and finish with toasted seeds.",
                likeCount: 128,
                commentCount: 14,
                createdAt: .hoursAgo(2)
            )

        return [
            lemonCreamPost,
            RecipePost(
                author: authors[1],
                recipeTitle: "Slow Tomato Farro",
                images: ["hearth", "grain", "market"],
                ingredients: [
                    Ingredient(name: "Farro", amount: "1 cup"),
                    Ingredient(name: "Cherry tomatoes", amount: "500 g"),
                    Ingredient(name: "Ricotta", amount: "4 tbsp"),
                    Ingredient(name: "Basil", amount: "1 handful")
                ],
                stepsPreview: "Let tomatoes collapse slowly, fold through nutty farro, and finish with ricotta.",
                likeCount: 94,
                commentCount: 9,
                createdAt: .daysAgo(1),
                isLikedByCurrentUser: true
            ),
            RecipePost(
                author: authors[2],
                recipeTitle: "Pear, Fennel & Hazelnut Salad",
                images: ["citrus"],
                ingredients: [
                    Ingredient(name: "Pear", amount: "2"),
                    Ingredient(name: "Fennel", amount: "1 bulb"),
                    Ingredient(name: "Hazelnuts", amount: "1/3 cup"),
                    Ingredient(name: "Cider vinegar", amount: "2 tbsp")
                ],
                stepsPreview: "Slice everything thinly, dress with cider vinaigrette, and scatter toasted hazelnuts.",
                likeCount: 76,
                commentCount: 6,
                createdAt: .daysAgo(2)
            ),
            RecipePost(
                id: "mock-charred-broccolini-cooked",
                author: authors[3],
                postType: .cookedRecipe,
                recipeTitle: "Sunday lunch from Mara's broccolini",
                recipeDescription: "Cooked with extra lemon and a softer finish for the table.",
                caption: "Cooked with extra lemon and a softer finish for the table.",
                images: ["garden"],
                ingredients: [
                    Ingredient(name: "Broccolini", amount: "2 bunches"),
                    Ingredient(name: "Creme fraiche", amount: "3 tbsp"),
                    Ingredient(name: "Lemon", amount: "1"),
                    Ingredient(name: "Pumpkin seeds", amount: "2 tbsp")
                ],
                stepsPreview: "Cooked with extra lemon and a softer finish for the table.",
                likeCount: 61,
                commentCount: 7,
                createdAt: .daysAgo(2),
                originalRecipeID: lemonCreamPost.id,
                originalRecipeAuthorID: lemonCreamPost.author.id,
                originalRecipeTitle: lemonCreamPost.recipeTitle,
                originalRecipeAuthorUsername: lemonCreamPost.author.username,
                originalRecipeImageURL: lemonCreamPost.imageURLs.first
            ),
            RecipePost(
                author: currentUser,
                recipeTitle: "Sourdough with Herbed Mushrooms",
                images: ["grain", "hearth"],
                ingredients: [
                    Ingredient(name: "Sourdough", amount: "2 slices"),
                    Ingredient(name: "Mixed mushrooms", amount: "250 g"),
                    Ingredient(name: "Garlic", amount: "1 clove"),
                    Ingredient(name: "Thyme", amount: "3 sprigs")
                ],
                stepsPreview: "Toast the bread deeply, cook mushrooms until glossy, and spoon them over warm sourdough.",
                likeCount: 53,
                commentCount: 5,
                createdAt: .daysAgo(3)
            ),
            RecipePost(
                author: authors[3],
                recipeTitle: "Golden Lentil Soup with Herb Oil",
                images: ["broth", "garden", "citrus"],
                ingredients: [
                    Ingredient(name: "Red lentils", amount: "1 cup"),
                    Ingredient(name: "Turmeric", amount: "1 tsp"),
                    Ingredient(name: "Coriander", amount: "1 bunch"),
                    Ingredient(name: "Yogurt", amount: "2 tbsp")
                ],
                stepsPreview: "Simmer lentils with warming spices, then brighten the bowl with herb oil.",
                likeCount: 141,
                commentCount: 18,
                createdAt: .daysAgo(4),
                isLikedByCurrentUser: true
            ),
            RecipePost(
                author: authors[0],
                recipeTitle: "Roasted Fig & Goat Cheese Tart",
                images: ["berry", "pastry", "market", "citrus", "grain"],
                ingredients: [
                    Ingredient(name: "Figs", amount: "8"),
                    Ingredient(name: "Goat cheese", amount: "120 g"),
                    Ingredient(name: "Puff pastry", amount: "1 sheet"),
                    Ingredient(name: "Honey", amount: "1 tbsp")
                ],
                stepsPreview: "Layer pastry with soft cheese and figs, then bake until burnished at the edges.",
                likeCount: 203,
                commentCount: 24,
                createdAt: .daysAgo(5)
            ),
            RecipePost(
                author: authors[1],
                recipeTitle: "Sesame Cucumber Noodles",
                images: ["market", "garden"],
                ingredients: [
                    Ingredient(name: "Rice noodles", amount: "180 g"),
                    Ingredient(name: "Cucumber", amount: "1"),
                    Ingredient(name: "Sesame paste", amount: "2 tbsp"),
                    Ingredient(name: "Scallions", amount: "3")
                ],
                stepsPreview: "Toss cool noodles with sesame dressing, crisp cucumber, and plenty of scallions.",
                likeCount: 88,
                commentCount: 11,
                createdAt: .daysAgo(6)
            )
        ]
    }

    private func mergedPosts(_ posts: [RecipePost], limit: Int) -> [RecipePost] {
        Array(
            Dictionary(grouping: posts, by: \.id)
                .compactMap { $0.value.first }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(limit)
        )
    }
}

enum PostDeletionError: LocalizedError {
    case unauthorized
    case missingPost
}

private extension Date {
    static func hoursAgo(_ hours: Int) -> Date {
        Calendar.current.date(byAdding: .hour, value: -hours, to: Date()) ?? Date()
    }

    static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
    }
}
