import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebaseExploreService: ExploreServiceProtocol {
    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func fetchExplorePosts(limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { RecipePost.firestorePost(from: $0.data(), id: $0.documentID) }
        #else
        return []
        #endif
    }

    func fetchTrendingPosts(limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .order(by: "likeCount", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { RecipePost.firestorePost(from: $0.data(), id: $0.documentID) }
        #else
        return []
        #endif
    }
}
