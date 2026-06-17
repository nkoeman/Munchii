import Foundation

protocol SearchServiceProtocol: AnyObject {
    func searchUsers(query: String, excluding currentUserID: User.ID?, limit: Int) async throws -> [User]
    func searchPosts(query: String, limit: Int) async throws -> [RecipePost]
}
