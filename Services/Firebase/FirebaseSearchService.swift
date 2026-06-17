import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebaseSearchService: SearchServiceProtocol {
    private let postSearchCandidateLimit = 120

    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func searchUsers(query: String, excluding currentUserID: User.ID?, limit: Int) async throws -> [User] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedQuery = trimmedQuery
            .lowercased()
            .replacingOccurrences(of: "@", with: "")

        guard !normalizedQuery.isEmpty else {
            #if canImport(FirebaseFirestore)
            let snapshot = try await database
                .collection("users")
                .order(by: "displayName")
                .limit(to: limit + 8)
                .getDocuments()

            return Array(
                snapshot.documents
                    .compactMap { User.firestoreUser(from: $0.data(), id: $0.documentID) }
                    .filter { $0.id != currentUserID }
                    .prefix(limit)
            )
            #else
            return []
            #endif
        }

        #if canImport(FirebaseFirestore)
        var usersByID: [User.ID: User] = [:]
        let displayNameEndText = trimmedQuery + "\u{f8ff}"

        let displayNameSnapshot = try await database
            .collection("users")
            .order(by: "displayName")
            .whereField("displayName", isGreaterThanOrEqualTo: trimmedQuery)
            .whereField("displayName", isLessThanOrEqualTo: displayNameEndText)
            .limit(to: limit)
            .getDocuments()

        let publicUsernameEndText = normalizedQuery + "\u{f8ff}"
        let publicUsernameSnapshot = try await database
            .collection("users")
            .order(by: "publicUsernameLowercase")
            .whereField("publicUsernameLowercase", isGreaterThanOrEqualTo: normalizedQuery)
            .whereField("publicUsernameLowercase", isLessThanOrEqualTo: publicUsernameEndText)
            .limit(to: limit)
            .getDocuments()

        let usernameQuery = normalizedQuery.hasPrefix("@") ? normalizedQuery : "@\(normalizedQuery)"
        let usernameEndText = usernameQuery + "\u{f8ff}"
        let legacyUsernameSnapshot = try await database
            .collection("users")
            .order(by: "username")
            .whereField("username", isGreaterThanOrEqualTo: usernameQuery)
            .whereField("username", isLessThanOrEqualTo: usernameEndText)
            .limit(to: limit)
            .getDocuments()

        for document in displayNameSnapshot.documents + publicUsernameSnapshot.documents + legacyUsernameSnapshot.documents {
            guard let user = User.firestoreUser(from: document.data(), id: document.documentID),
                  user.id != currentUserID
            else {
                continue
            }

            usersByID[user.id] = user
        }

        return Array(
            usersByID.values
                .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
                .prefix(limit)
        )
        #else
        return []
        #endif
    }

    func searchPosts(query: String, limit: Int) async throws -> [RecipePost] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedQuery = trimmedQuery.lowercased()

        guard !normalizedQuery.isEmpty else {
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

        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .order(by: "createdAt", descending: true)
            .limit(to: postSearchCandidateLimit)
            .getDocuments()

        return Array(
            snapshot.documents
                .compactMap { RecipePost.firestorePost(from: $0.data(), id: $0.documentID) }
                .filter { post in
                    post.recipeTitle.lowercased().contains(normalizedQuery)
                        || post.ingredients.contains { $0.name.lowercased().contains(normalizedQuery) }
                }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(limit)
        )
        #else
        return []
        #endif
    }
}
