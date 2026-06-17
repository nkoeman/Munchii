import Combine
import Foundation

protocol PostServiceProtocol: AnyObject {
    var postsPublisher: AnyPublisher<[RecipePost], Never> { get }

    func fetchFeedPosts() -> [RecipePost]
    func fetchFeedPosts(limit: Int) async throws -> [RecipePost]
    func fetchFeedPosts(forUserIDs userIDs: [User.ID], limit: Int) async throws -> [RecipePost]
    func fetchGlobalPosts(limit: Int) async throws -> [RecipePost]
    func fetchExplorePosts(followingUserIDs: [User.ID], currentUserID: User.ID?, limit: Int) async throws -> [RecipePost]
    func fetchPosts(forUserID userID: User.ID) -> [RecipePost]
    func fetchPosts(forUserID userID: User.ID, limit: Int) async throws -> [RecipePost]
    func fetchPost(postID: RecipePost.ID) async throws -> RecipePost?
    func createPost(_ post: RecipePost)
    func savePost(_ post: RecipePost) async throws -> RecipePost
    func deletePost(_ post: RecipePost, actingUserID: User.ID) async throws
    func updateAuthor(_ user: User)

    @discardableResult
    func toggleLike(for postID: RecipePost.ID) -> RecipePost?

    @discardableResult
    func toggleLike(postID: RecipePost.ID, userID: User.ID) async throws -> RecipePost?

    @discardableResult
    func toggleLike(postID: RecipePost.ID, user: User) async throws -> RecipePost?

    func isPostLikedByUser(postID: RecipePost.ID, userID: User.ID) async throws -> Bool
    func fetchComments(postID: RecipePost.ID, limit: Int) async throws -> [Comment]
    func addComment(postID: RecipePost.ID, text: String, author: User) async throws -> Comment
}
