import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebaseCookbookService: CookbookServiceProtocol {
    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func fetchMyRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .whereField("authorID", isEqualTo: userID)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { RecipePost.firestorePost(from: $0.data(), id: $0.documentID) }
        #else
        return []
        #endif
    }

    func fetchSavedRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("savedRecipes")
            .order(by: "savedAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        let orderedPostIDs = snapshot.documents.compactMap { document -> String? in
            let data = document.data()
            return (data["postId"] as? String) ?? document.documentID
        }

        guard !orderedPostIDs.isEmpty else { return [] }

        var postsByID: [RecipePost.ID: RecipePost] = [:]

        for chunk in orderedPostIDs.chunked(into: 10) {
            let postsSnapshot = try await database
                .collection("posts")
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()

            for document in postsSnapshot.documents {
                if let post = RecipePost.firestorePost(from: document.data(), id: document.documentID) {
                    postsByID[post.id] = post
                }
            }
        }

        return orderedPostIDs.compactMap { postID in
            guard var post = postsByID[postID] else { return nil }
            post.isSavedByCurrentUser = true
            return post
        }
        #else
        return []
        #endif
    }

    func fetchCookedRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("cookedRecipes")
            .order(by: "cookedAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        let orderedPostIDs = snapshot.documents.compactMap { document -> String? in
            let data = document.data()
            return (data["cookedPostId"] as? String)
                ?? (data["recipeId"] as? String)
                ?? document.documentID
        }

        guard !orderedPostIDs.isEmpty else { return [] }
        return try await fetchPosts(with: orderedPostIDs)
        #else
        return []
        #endif
    }

    func saveRecipe(userID: User.ID, postID: RecipePost.ID) async throws {
        #if canImport(FirebaseFirestore)
        let postSnapshot = try await database
            .collection("posts")
            .document(postID)
            .getDocument()

        if let authorID = postSnapshot.data()?["authorID"] as? String, authorID == userID {
            return
        }

        try await database
            .collection("users")
            .document(userID)
            .collection("savedRecipes")
            .document(postID)
            .setData([
                "postId": postID,
                "savedAt": FieldValue.serverTimestamp()
            ], merge: true)
        #endif
    }

    func removeSavedRecipe(userID: User.ID, postID: RecipePost.ID) async throws {
        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(userID)
            .collection("savedRecipes")
            .document(postID)
            .delete()
        #endif
    }

    func isRecipeSaved(userID: User.ID, postID: RecipePost.ID) async throws -> Bool {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("savedRecipes")
            .document(postID)
            .getDocument()

        return snapshot.exists
        #else
        return false
        #endif
    }

    func markRecipeCooked(userID: User.ID, recipeID: RecipePost.ID, cookedPostID: RecipePost.ID?) async throws {
        #if canImport(FirebaseFirestore)
        var data: [String: Any] = [
            "recipeId": recipeID,
            "cookedAt": FieldValue.serverTimestamp()
        ]

        if let cookedPostID {
            data["cookedPostId"] = cookedPostID
        }

        try await database
            .collection("users")
            .document(userID)
            .collection("cookedRecipes")
            .document(recipeID)
            .setData(data, merge: true)
        #endif
    }

    func fetchMenus(userID: User.ID) async throws -> [CookbookMenu] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("menus")
            .order(by: "updatedAt", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap { menu(from: $0) }
        #else
        return []
        #endif
    }

    func createMenu(userID: User.ID, name: String) async throws -> CookbookMenu {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let menu = CookbookMenu(name: trimmedName)

        #if canImport(FirebaseFirestore)
        let menuRef = database
            .collection("users")
            .document(userID)
            .collection("menus")
            .document(menu.id)

        try await menuRef.setData([
            "id": menu.id,
            "name": trimmedName,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
            "recipeCount": 0
        ], merge: true)
        #endif

        return menu
    }

    func renameMenu(userID: User.ID, menuID: CookbookMenu.ID, newName: String) async throws {
        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(userID)
            .collection("menus")
            .document(menuID)
            .updateData([
                "name": newName.trimmingCharacters(in: .whitespacesAndNewlines),
                "updatedAt": FieldValue.serverTimestamp()
            ])
        #endif
    }

    func deleteMenu(userID: User.ID, menuID: CookbookMenu.ID) async throws {
        #if canImport(FirebaseFirestore)
        let menuRef = database
            .collection("users")
            .document(userID)
            .collection("menus")
            .document(menuID)

        let recipesSnapshot = try await menuRef.collection("recipes").getDocuments()
        let batch = database.batch()

        recipesSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        batch.deleteDocument(menuRef)

        try await batch.commit()
        #endif
    }

    func addRecipeToMenu(userID: User.ID, menuID: CookbookMenu.ID, postID: RecipePost.ID) async throws -> Bool {
        #if canImport(FirebaseFirestore)
        let menuRef = database
            .collection("users")
            .document(userID)
            .collection("menus")
            .document(menuID)
        let recipeRef = menuRef.collection("recipes").document(postID)
        let recipeSnapshot = try await recipeRef.getDocument()

        guard !recipeSnapshot.exists else { return false }

        let batch = database.batch()
        batch.setData([
            "postId": postID,
            "addedAt": FieldValue.serverTimestamp()
        ], forDocument: recipeRef, merge: true)
        batch.updateData([
            "recipeCount": FieldValue.increment(Int64(1)),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: menuRef)

        try await batch.commit()
        return true
        #else
        return false
        #endif
    }

    func removeRecipeFromMenu(userID: User.ID, menuID: CookbookMenu.ID, postID: RecipePost.ID) async throws {
        #if canImport(FirebaseFirestore)
        let menuRef = database
            .collection("users")
            .document(userID)
            .collection("menus")
            .document(menuID)
        let recipeRef = menuRef.collection("recipes").document(postID)
        let recipeSnapshot = try await recipeRef.getDocument()

        guard recipeSnapshot.exists else { return }

        let batch = database.batch()
        batch.deleteDocument(recipeRef)
        batch.updateData([
            "recipeCount": FieldValue.increment(Int64(-1)),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: menuRef)
        try await batch.commit()
        #endif
    }

    func fetchRecipesInMenu(userID: User.ID, menuID: CookbookMenu.ID) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("menus")
            .document(menuID)
            .collection("recipes")
            .order(by: "addedAt", descending: true)
            .getDocuments()

        let orderedPostIDs = snapshot.documents.compactMap { document -> String? in
            (document.data()["postId"] as? String) ?? document.documentID
        }

        guard !orderedPostIDs.isEmpty else { return [] }

        return try await fetchPosts(with: orderedPostIDs)
        #else
        return []
        #endif
    }

    #if canImport(FirebaseFirestore)
    private func fetchPosts(with orderedPostIDs: [RecipePost.ID]) async throws -> [RecipePost] {
        var postsByID: [RecipePost.ID: RecipePost] = [:]

        for chunk in orderedPostIDs.chunked(into: 10) {
            let postsSnapshot = try await database
                .collection("posts")
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()

            for document in postsSnapshot.documents {
                if let post = RecipePost.firestorePost(from: document.data(), id: document.documentID) {
                    postsByID[post.id] = post
                }
            }
        }

        return orderedPostIDs.compactMap { postsByID[$0] }
    }

    private func menu(from document: QueryDocumentSnapshot) -> CookbookMenu? {
        let data = document.data()
        let name = (data["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !name.isEmpty else { return nil }

        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? createdAt
        let recipeCount = data["recipeCount"] as? Int ?? 0

        return CookbookMenu(
            id: (data["id"] as? String) ?? document.documentID,
            name: name,
            createdAt: createdAt,
            updatedAt: updatedAt,
            recipeCount: recipeCount
        )
    }
    #endif
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }

        return stride(from: 0, to: count, by: size).map { startIndex in
            Array(self[startIndex..<Swift.min(startIndex + size, count)])
        }
    }
}
