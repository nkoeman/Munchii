import Combine
import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebasePostService: PostServiceProtocol {
    private let postsSubject = CurrentValueSubject<[RecipePost], Never>([])
    private let notificationService: NotificationServiceProtocol?

    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    init(notificationService: NotificationServiceProtocol? = nil) {
        self.notificationService = notificationService
    }

    var postsPublisher: AnyPublisher<[RecipePost], Never> {
        postsSubject.eraseToAnyPublisher()
    }

    func fetchFeedPosts() -> [RecipePost] {
        return postsSubject.value
    }

    func fetchFeedPosts(limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        let posts = snapshot.documents.compactMap { post(from: $0) }
        postsSubject.send(posts)
        return posts
        #else
        return postsSubject.value
        #endif
    }

    func fetchFeedPosts(forUserIDs userIDs: [User.ID], limit: Int) async throws -> [RecipePost] {
        let uniqueUserIDs = Array(Set(userIDs)).filter { !$0.isEmpty }
        guard !uniqueUserIDs.isEmpty else { return [] }

        #if canImport(FirebaseFirestore)
        var posts: [RecipePost] = []

        for chunk in uniqueUserIDs.chunked(into: 10) {
            let snapshot = try await database
                .collection("posts")
                .whereField("authorID", in: chunk)
                .order(by: "createdAt", descending: true)
                .limit(to: limit)
                .getDocuments()

            posts.append(contentsOf: snapshot.documents.compactMap { post(from: $0) })
        }

        posts.sort { $0.createdAt > $1.createdAt }
        let limitedPosts = Array(posts.prefix(limit))
        postsSubject.send(limitedPosts)
        return limitedPosts
        #else
        return Array(
            postsSubject.value
                .filter { uniqueUserIDs.contains($0.author.id) }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(limit)
        )
        #endif
    }

    func fetchGlobalPosts(limit: Int) async throws -> [RecipePost] {
        try await fetchFeedPosts(limit: limit)
    }

    func fetchExplorePosts(followingUserIDs: [User.ID], currentUserID: User.ID?, limit: Int) async throws -> [RecipePost] {
        let followedAndOwnIDs = Array(Set(followingUserIDs + [currentUserID].compactMap { $0 })).filter { !$0.isEmpty }
        let followedPosts = try await fetchFeedPosts(forUserIDs: followedAndOwnIDs, limit: limit)
        let globalPosts = try await fetchGlobalPosts(limit: limit)
        let mergedPosts = mergeExplorePosts(followedPosts + globalPosts, limit: limit)
            .filter { post in
                guard let currentUserID else { return true }
                return !post.isOwned(by: currentUserID)
            }
        postsSubject.send(mergedPosts)
        return mergedPosts
    }

    func fetchPosts(forUserID userID: User.ID) -> [RecipePost] {
        postsSubject.value
            .filter { $0.author.id == userID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func fetchPosts(forUserID userID: User.ID, limit: Int) async throws -> [RecipePost] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .whereField("authorID", isEqualTo: userID)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        let posts = snapshot.documents.compactMap { post(from: $0) }
        mergeCachedPosts(posts)
        return posts
        #else
        return fetchPosts(forUserID: userID)
        #endif
    }

    func fetchPost(postID: RecipePost.ID) async throws -> RecipePost? {
        if let cachedPost = postsSubject.value.first(where: { $0.id == postID }) {
            return cachedPost
        }

        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .document(postID)
            .getDocument()

        guard let data = snapshot.data(),
              let fetchedPost = post(from: data, id: snapshot.documentID) else {
            return nil
        }

        mergeCachedPosts([fetchedPost])
        return fetchedPost
        #else
        return nil
        #endif
    }

    func createPost(_ post: RecipePost) {
        var posts = postsSubject.value
        posts.insert(post, at: 0)
        postsSubject.send(posts)
    }

    func savePost(_ post: RecipePost) async throws -> RecipePost {
        #if canImport(FirebaseFirestore)
        let document = database.collection("posts").document(post.id)
        try await document.setData(data(from: post), merge: true)
        #endif

        createPost(post)
        return post
    }

    func deletePost(_ post: RecipePost, actingUserID: User.ID) async throws {
        guard post.author.id == actingUserID else {
            throw PostDeletionError.unauthorized
        }

        #if canImport(FirebaseFirestore)
        let postRef = database.collection("posts").document(post.id)
        let snapshot = try await postRef.getDocument()

        guard snapshot.exists else {
            removeCachedPost(postID: post.id)
            throw PostDeletionError.missingPost
        }

        let likesSnapshot = try await postRef.collection("likes").getDocuments()
        let commentsSnapshot = try await postRef.collection("comments").getDocuments()
        let batch = database.batch()

        likesSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        commentsSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        batch.deleteDocument(postRef)

        try await batch.commit()
        #endif

        removeCachedPost(postID: post.id)
    }

    func updateAuthor(_ user: User) {
        var posts = postsSubject.value

        for index in posts.indices where posts[index].author.id == user.id {
            posts[index].author = user
        }

        postsSubject.send(posts)
    }

    @discardableResult
    func toggleLike(for postID: RecipePost.ID) -> RecipePost? {
        var posts = postsSubject.value
        guard let index = posts.firstIndex(where: { $0.id == postID }) else { return nil }

        posts[index].isLikedByCurrentUser.toggle()
        posts[index].likeCount = posts[index].isLikedByCurrentUser
            ? posts[index].likeCount + 1
            : max(0, posts[index].likeCount - 1)

        postsSubject.send(posts)
        return posts[index]
    }

    @discardableResult
    func toggleLike(postID: RecipePost.ID, userID: User.ID) async throws -> RecipePost? {
        let user = User(
            id: userID,
            displayName: "Someone",
            username: "@\(userID.prefix(8))",
            publicUsername: nil,
            bio: "",
            avatarInitials: "PL"
        )

        return try await toggleLike(postID: postID, user: user)
    }

    @discardableResult
    func toggleLike(postID: RecipePost.ID, user: User) async throws -> RecipePost? {
        #if canImport(FirebaseFirestore)
        let postRef = database.collection("posts").document(postID)
        let likeRef = postRef.collection("likes").document(user.id)
        let likeSnapshot = try await likeRef.getDocument()

        if likeSnapshot.exists {
            try await likeRef.delete()
            try await postRef.updateData(["likeCount": FieldValue.increment(Int64(-1))])
            return updateCachedLike(postID: postID, isLiked: false, delta: -1)
        } else {
            try await likeRef.setData([
                "userId": user.id,
                "createdAt": FieldValue.serverTimestamp()
            ])
            try await postRef.updateData(["likeCount": FieldValue.increment(Int64(1))])
            try? await createLikeNotification(postID: postID, actor: user)
            return updateCachedLike(postID: postID, isLiked: true, delta: 1)
        }
        #else
        return toggleLike(for: postID)
        #endif
    }

    func isPostLikedByUser(postID: RecipePost.ID, userID: User.ID) async throws -> Bool {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .document(postID)
            .collection("likes")
            .document(userID)
            .getDocument()

        return snapshot.exists
        #else
        return postsSubject.value.first(where: { $0.id == postID })?.isLikedByCurrentUser ?? false
        #endif
    }

    func fetchComments(postID: RecipePost.ID, limit: Int) async throws -> [Comment] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("posts")
            .document(postID)
            .collection("comments")
            .order(by: "createdAt", descending: false)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { comment(from: $0, postID: postID) }
        #else
        return []
        #endif
    }

    func addComment(postID: RecipePost.ID, text: String, author: User) async throws -> Comment {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let comment = Comment(
            postID: postID,
            userID: author.id,
            userDisplayName: author.displayName,
            text: trimmedText
        )

        #if canImport(FirebaseFirestore)
        let postRef = database.collection("posts").document(postID)
        try await postRef
            .collection("comments")
            .document(comment.id)
            .setData(data(from: comment))

        try await postRef.updateData(["commentCount": FieldValue.increment(Int64(1))])
        try? await createCommentNotification(comment: comment, postID: postID, actor: author)
        #endif

        updateCachedCommentCount(postID: postID, delta: 1)
        return comment
    }

    private func updateCachedLike(postID: RecipePost.ID, isLiked: Bool, delta: Int) -> RecipePost? {
        var posts = postsSubject.value
        guard let index = posts.firstIndex(where: { $0.id == postID }) else { return nil }

        posts[index].isLikedByCurrentUser = isLiked
        posts[index].likeCount = max(0, posts[index].likeCount + delta)
        postsSubject.send(posts)
        return posts[index]
    }

    private func updateCachedCommentCount(postID: RecipePost.ID, delta: Int) {
        var posts = postsSubject.value
        guard let index = posts.firstIndex(where: { $0.id == postID }) else { return }

        posts[index].commentCount = max(0, posts[index].commentCount + delta)
        postsSubject.send(posts)
    }

    private func mergeCachedPosts(_ incomingPosts: [RecipePost]) {
        var posts = postsSubject.value

        for incomingPost in incomingPosts {
            if let index = posts.firstIndex(where: { $0.id == incomingPost.id }) {
                var mergedPost = incomingPost
                mergedPost.isLikedByCurrentUser = posts[index].isLikedByCurrentUser
                posts[index] = mergedPost
            } else {
                posts.append(incomingPost)
            }
        }

        posts.sort { $0.createdAt > $1.createdAt }
        postsSubject.send(posts)
    }

    private func removeCachedPost(postID: RecipePost.ID) {
        var posts = postsSubject.value
        posts.removeAll { $0.id == postID }
        postsSubject.send(posts)
    }

    private func mergeExplorePosts(_ posts: [RecipePost], limit: Int) -> [RecipePost] {
        Array(
            Dictionary(grouping: posts, by: \.id)
                .compactMap { $0.value.first }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(limit)
        )
    }

    #if canImport(FirebaseFirestore)
    private func post(from document: QueryDocumentSnapshot) -> RecipePost? {
        post(from: document.data(), id: document.documentID)
    }

    private func comment(from document: QueryDocumentSnapshot, postID: RecipePost.ID) -> Comment? {
        let data = document.data()
        guard
            let userID = data["userId"] as? String ?? data["userID"] as? String,
            let userDisplayName = data["userDisplayName"] as? String,
            let text = data["text"] as? String
        else {
            return nil
        }

        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
            ?? data["createdAt"] as? Date
            ?? Date()

        return Comment(
            id: data["id"] as? String ?? document.documentID,
            postID: postID,
            userID: userID,
            userDisplayName: userDisplayName,
            text: text,
            createdAt: createdAt
        )
    }

    private func post(from data: [String: Any], id: String) -> RecipePost? {
        let recipeTitle = (data["recipeTitle"] as? String)
            ?? (data["caption"] as? String)
            ?? (data["originalRecipeTitle"] as? String)
            ?? "Cooked result"
        let postType = (data["postType"] as? String).flatMap(RecipePostType.init(rawValue:)) ?? .originalRecipe

        let authorID = data["authorID"] as? String ?? ""
        let authorDisplayName = data["authorDisplayName"] as? String ?? "Munchii Cook"
        let authorUsername = data["authorUsername"] as? String ?? "@\(authorID.prefix(8))"
        let authorPublicUsername = data["authorPublicUsername"] as? String
        let authorAvatarInitials = data["authorAvatarInitials"] as? String ?? initials(from: authorDisplayName)
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
            ?? data["createdAt"] as? Date
            ?? Date()

        let author = User(
            id: authorID,
            displayName: authorDisplayName,
            username: authorUsername,
            publicUsername: authorPublicUsername,
            publicUsernameLowercase: data["authorPublicUsernameLowercase"] as? String,
            preferredLanguage: (data["authorPreferredLanguage"] as? String).flatMap(AppLanguage.init(rawValue:)),
            email: data["authorEmail"] as? String,
            bio: data["authorBio"] as? String ?? "",
            avatarInitials: authorAvatarInitials,
            avatarPlaceholderIdentifier: data["authorAvatarPlaceholderIdentifier"] as? String,
            profileImageURL: data["authorProfileImageURL"] as? String
        )

        let ingredientCatalog = (data["ingredientCatalog"] as? [[String: Any]] ?? [])
            .compactMap { Ingredient.firestoreIngredient(from: $0, id: $0["id"] as? String ?? UUID().uuidString) }
        let ingredientNames = data["ingredientNames"] as? [String] ?? []
        let structuredIngredients = (data["ingredients"] as? [[String: Any]] ?? []).compactMap(RecipeIngredient.firestoreIngredient(from:))
        let structuredSteps = (data["steps"] as? [[String: Any]] ?? []).compactMap(RecipeStep.firestoreStep(from:))

        return RecipePost(
            id: id,
            author: author,
            postType: postType,
            recipeTitle: recipeTitle,
            recipeDescription: data["description"] as? String ?? "",
            caption: data["caption"] as? String,
            images: data["imagePlaceholders"] as? [String] ?? [RecipeImageTheme.garden.rawValue],
            imageURLs: data["imageURLs"] as? [String] ?? [],
            servings: data["servings"] as? Int,
            structuredIngredients: structuredIngredients,
            structuredSteps: structuredSteps,
            ingredients: ingredientCatalog.isEmpty ? ingredientNames.map { Ingredient(name: $0) } : ingredientCatalog,
            stepsPreview: data["stepsPreview"] as? String ?? "",
            likeCount: data["likeCount"] as? Int ?? 0,
            commentCount: data["commentCount"] as? Int ?? 0,
            createdAt: createdAt,
            originalRecipeID: data["originalRecipeId"] as? String,
            originalRecipeAuthorID: data["originalRecipeAuthorId"] as? String,
            originalRecipeTitle: data["originalRecipeTitle"] as? String,
            originalRecipeAuthorUsername: data["originalRecipeAuthorUsername"] as? String,
            originalRecipeImageURL: data["originalRecipeImageURL"] as? String,
            isLikedByCurrentUser: false,
            isSavedByCurrentUser: false
        )
    }

    private func data(from post: RecipePost) -> [String: Any] {
        var data: [String: Any] = [
            "id": post.id,
            "postType": post.postType.rawValue,
            "authorID": post.author.id,
            "authorDisplayName": post.author.displayName,
            "authorUsername": post.author.username,
            "authorAvatarInitials": post.author.avatarInitials,
            "authorAvatarPlaceholderIdentifier": post.author.avatarPlaceholderIdentifier,
            "recipeTitle": post.recipeTitle,
            "description": post.recipeDescription,
            "caption": post.displayCaption,
            "servings": post.servings as Any,
            "ingredientNames": post.ingredients.map(\.name),
            "ingredientCatalog": post.ingredients.map { ingredient in
                [
                    "id": ingredient.id,
                    "displayName": ingredient.displayName,
                    "nameNl": ingredient.nameNl,
                    "normalizedName": ingredient.normalizedName,
                    "category": ingredient.category,
                    "subcategory": ingredient.subcategory,
                    "form": ingredient.form,
                    "aliases": ingredient.aliases,
                    "popularityScore": ingredient.popularityScore,
                    "isActive": ingredient.isActive,
                    "localeTags": ingredient.localeTags,
                    "dietTags": ingredient.dietTags
                ] as [String: Any]
            },
            "ingredients": post.recipeIngredients.map { ingredient in
                [
                    "id": ingredient.id.uuidString,
                    "text": ingredient.text
                ] as [String: Any]
            },
            "stepsPreview": post.stepsPreview,
            "steps": post.recipeSteps.map { step in
                [
                    "id": step.id,
                    "order": step.order,
                    "instruction": step.instruction,
                    "durationMinutes": step.durationMinutes as Any
                ] as [String: Any]
            },
            "imagePlaceholders": post.images,
            "imageURLs": post.imageURLs,
            "likeCount": post.likeCount,
            "commentCount": post.commentCount,
            "createdAt": Timestamp(date: post.createdAt),
            "updatedAt": FieldValue.serverTimestamp()
        ]

        if let originalRecipeID = post.originalRecipeID {
            data["originalRecipeId"] = originalRecipeID
        }

        if let originalRecipeAuthorID = post.originalRecipeAuthorID {
            data["originalRecipeAuthorId"] = originalRecipeAuthorID
        }

        if let originalRecipeTitle = post.originalRecipeTitle {
            data["originalRecipeTitle"] = originalRecipeTitle
        }

        if let originalRecipeAuthorUsername = post.originalRecipeAuthorUsername {
            data["originalRecipeAuthorUsername"] = originalRecipeAuthorUsername
        }

        if let originalRecipeImageURL = post.originalRecipeImageURL {
            data["originalRecipeImageURL"] = originalRecipeImageURL
        }

        if let authorEmail = post.author.email {
            data["authorEmail"] = authorEmail
        }

        if let authorPublicUsername = post.author.publicUsername {
            data["authorPublicUsername"] = authorPublicUsername
        }

        if let authorPublicUsernameLowercase = post.author.publicUsernameLowercase {
            data["authorPublicUsernameLowercase"] = authorPublicUsernameLowercase
        }

        if let authorPreferredLanguage = post.author.preferredLanguage {
            data["authorPreferredLanguage"] = authorPreferredLanguage.rawValue
        }

        if let authorProfileImageURL = post.author.profileImageURL {
            data["authorProfileImageURL"] = authorProfileImageURL
        }

        if !post.author.bio.isEmpty {
            data["authorBio"] = post.author.bio
        }

        return data
    }

    private func data(from comment: Comment) -> [String: Any] {
        [
            "id": comment.id,
            "userId": comment.userID,
            "userDisplayName": comment.userDisplayName,
            "text": comment.text,
            "createdAt": Timestamp(date: comment.createdAt)
        ]
    }

    private func createLikeNotification(postID: RecipePost.ID, actor: User) async throws {
        guard let notificationService,
              let post = try await fetchPostForNotification(postID: postID),
              post.author.id != actor.id
        else {
            return
        }

        let notification = AppNotification(
            id: "like-\(postID)-\(actor.id)",
            type: .like,
            recipientUserID: post.author.id,
            actorUserID: actor.id,
            actorDisplayName: actor.displayName,
            actorAvatarInitials: actor.avatarInitials,
            actorProfileImageURL: actor.profileImageURL,
            targetPostID: postID,
            recipeTitle: post.recipeTitle
        )

        try await notificationService.createNotification(notification)
    }

    private func createCommentNotification(comment: Comment, postID: RecipePost.ID, actor: User) async throws {
        guard let notificationService,
              let post = try await fetchPostForNotification(postID: postID),
              post.author.id != actor.id
        else {
            return
        }

        let notification = AppNotification(
            id: "comment-\(comment.id)",
            type: .comment,
            recipientUserID: post.author.id,
            actorUserID: actor.id,
            actorDisplayName: actor.displayName,
            actorAvatarInitials: actor.avatarInitials,
            actorProfileImageURL: actor.profileImageURL,
            targetPostID: postID,
            targetCommentID: comment.id,
            recipeTitle: post.recipeTitle,
            previewText: comment.text
        )

        try await notificationService.createNotification(notification)
    }

    private func fetchPostForNotification(postID: RecipePost.ID) async throws -> RecipePost? {
        if let cachedPost = postsSubject.value.first(where: { $0.id == postID }) {
            return cachedPost
        }

        #if canImport(FirebaseFirestore)
        let snapshot = try await database.collection("posts").document(postID).getDocument()
        guard let data = snapshot.data() else { return nil }
        return post(from: data, id: snapshot.documentID)
        #else
        return nil
        #endif
    }

    private func initials(from name: String) -> String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let value = parts.map(String.init).joined().uppercased()
        return value.isEmpty ? "PC" : value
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
