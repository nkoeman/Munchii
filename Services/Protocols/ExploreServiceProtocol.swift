import Foundation

protocol ExploreServiceProtocol: AnyObject {
    func fetchExplorePosts(limit: Int) async throws -> [RecipePost]
    func fetchTrendingPosts(limit: Int) async throws -> [RecipePost]
}
