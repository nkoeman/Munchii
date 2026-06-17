import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebaseUserService: UserServiceProtocol {
    private let usernameUnavailableDomain = "FirebaseUserService.PublicUsername"

    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func fetchUser(id: User.ID) async throws -> User? {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(id)
            .getDocument()

        guard let data = snapshot.data() else { return nil }
        return user(from: data, id: id)
        #else
        return nil
        #endif
    }

    func fetchSuggestedUsers(excluding userID: User.ID, limit: Int) async throws -> [User] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .order(by: "displayName")
            .limit(to: limit + 8)
            .getDocuments()

        return Array(
            snapshot.documents
                .compactMap { user(from: $0.data(), id: $0.documentID) }
                .filter { $0.id != userID }
                .prefix(limit)
        )
        #else
        return []
        #endif
    }

    func searchUsers(matching query: String, excluding userID: User.ID, limit: Int) async throws -> [User] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !normalizedQuery.isEmpty else {
            return try await fetchSuggestedUsers(excluding: userID, limit: limit)
        }

        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .order(by: "displayName")
            .limit(to: 60)
            .getDocuments()

        return Array(
            snapshot.documents
                .compactMap { user(from: $0.data(), id: $0.documentID) }
                .filter { user in
                    user.id != userID
                        && (
                            user.displayName.lowercased().contains(normalizedQuery)
                            || user.displayUsername.lowercased().contains(normalizedQuery)
                            || user.usernameBody.lowercased().contains(normalizedQuery)
                        )
                }
                .prefix(limit)
        )
        #else
        return []
        #endif
    }

    func createUserIfNeeded(_ user: User) async throws -> User {
        #if canImport(FirebaseFirestore)
        if let existingUser = try await fetchUser(id: user.id) {
            return existingUser
        }

        var data = data(from: user)
        data["createdAt"] = FieldValue.serverTimestamp()
        data["updatedAt"] = FieldValue.serverTimestamp()

        try await database
            .collection("users")
            .document(user.id)
            .setData(data, merge: true)

        return user
        #else
        return user
        #endif
    }

    func isPublicUsernameAvailable(_ username: String, for userID: User.ID?) async throws -> Bool {
        let normalized = normalize(username)
        guard !normalized.isEmpty else { return false }

        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("usernames")
            .document(normalized)
            .getDocument()

        guard snapshot.exists else { return true }
        return (snapshot.data()?["userID"] as? String) == userID
        #else
        return false
        #endif
    }

    func claimPublicUsername(_ username: String, for user: User) async throws -> User {
        let normalized = normalize(username)
        guard !normalized.isEmpty else {
            throw PublicUsernameError.invalid
        }

        #if canImport(FirebaseFirestore)
        let userRef = database.collection("users").document(user.id)
        let usernameRef = database.collection("usernames").document(normalized)

        do {
            _ = try await database.runTransaction { transaction, errorPointer in
                let usernameSnapshot: DocumentSnapshot
                let userSnapshot: DocumentSnapshot

                do {
                    usernameSnapshot = try transaction.getDocument(usernameRef)
                    userSnapshot = try transaction.getDocument(userRef)
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }

                if let data = usernameSnapshot.data(),
                   let ownerID = data["userID"] as? String,
                   ownerID != user.id {
                    errorPointer?.pointee = NSError(domain: self.usernameUnavailableDomain, code: 1)
                    return nil
                }

                let previousUsername = userSnapshot.data()?["publicUsernameLowercase"] as? String

                if let previousUsername,
                   previousUsername != normalized {
                    let previousRef = self.database.collection("usernames").document(previousUsername)
                    transaction.deleteDocument(previousRef)
                }

                transaction.setData([
                    "userID": user.id,
                    "createdAt": usernameSnapshot.exists
                        ? (usernameSnapshot.data()?["createdAt"] ?? FieldValue.serverTimestamp())
                        : FieldValue.serverTimestamp()
                ], forDocument: usernameRef, merge: true)

                transaction.setData([
                    "publicUsername": normalized,
                    "publicUsernameLowercase": normalized,
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: userRef, merge: true)

                return nil
            }
        } catch {
            let nsError = error as NSError
            if nsError.domain == usernameUnavailableDomain, nsError.code == 1 {
                throw PublicUsernameError.unavailable
            }
            throw error
        }
        #endif

        return user.updatedPublicUsername(normalized)
    }

    func updateUserProfile(_ user: User, displayName: String, bio: String) async throws -> User {
        let updatedUser = user.updated(displayName: displayName, bio: bio)

        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(user.id)
            .setData([
                "displayName": updatedUser.displayName,
                "bio": updatedUser.bio,
                "avatarInitials": updatedUser.avatarInitials,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true)
        #endif

        return updatedUser
    }

    func updatePreferredLanguage(_ language: AppLanguage, for user: User) async throws -> User {
        let updatedUser = user.updatedPreferredLanguage(language)

        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(user.id)
            .setData([
                "preferredLanguage": language.rawValue,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true)
        #endif

        return updatedUser
    }

    func setOnboardingCompleted(_ completed: Bool, for user: User) async throws -> User {
        let updatedUser = user.withOnboardingCompleted(completed)

        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(user.id)
            .setData([
                "hasCompletedOnboarding": completed,
                "onboardingCompleted": completed,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true)
        #endif

        return updatedUser
    }

    func followUser(currentUserID: User.ID, targetUserID: User.ID) async throws {
        guard currentUserID != targetUserID else { return }

        #if canImport(FirebaseFirestore)
        let currentUserRef = database.collection("users").document(currentUserID)
        let targetUserRef = database.collection("users").document(targetUserID)
        let followingRef = currentUserRef.collection("following").document(targetUserID)
        let followerRef = targetUserRef.collection("followers").document(currentUserID)

        let alreadyFollowing = try await followingRef.getDocument().exists
        guard !alreadyFollowing else { return }

        let batch = database.batch()
        batch.setData([
            "followingId": targetUserID,
            "createdAt": FieldValue.serverTimestamp()
        ], forDocument: followingRef)
        batch.setData([
            "followerId": currentUserID,
            "createdAt": FieldValue.serverTimestamp()
        ], forDocument: followerRef)
        batch.updateData([
            "followingCount": FieldValue.increment(Int64(1)),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: currentUserRef)
        batch.updateData([
            "followerCount": FieldValue.increment(Int64(1)),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: targetUserRef)

        try await batch.commit()
        #endif
    }

    func unfollowUser(currentUserID: User.ID, targetUserID: User.ID) async throws {
        guard currentUserID != targetUserID else { return }

        #if canImport(FirebaseFirestore)
        let currentUserRef = database.collection("users").document(currentUserID)
        let targetUserRef = database.collection("users").document(targetUserID)
        let followingRef = currentUserRef.collection("following").document(targetUserID)
        let followerRef = targetUserRef.collection("followers").document(currentUserID)

        let isFollowing = try await followingRef.getDocument().exists
        guard isFollowing else { return }

        let batch = database.batch()
        batch.deleteDocument(followingRef)
        batch.deleteDocument(followerRef)
        batch.updateData([
            "followingCount": FieldValue.increment(Int64(-1)),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: currentUserRef)
        batch.updateData([
            "followerCount": FieldValue.increment(Int64(-1)),
            "updatedAt": FieldValue.serverTimestamp()
        ], forDocument: targetUserRef)

        try await batch.commit()
        #endif
    }

    func isFollowing(currentUserID: User.ID, targetUserID: User.ID) async throws -> Bool {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(currentUserID)
            .collection("following")
            .document(targetUserID)
            .getDocument()

        return snapshot.exists
        #else
        return false
        #endif
    }

    func fetchFollowers(userID: User.ID) async throws -> [User.ID] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("followers")
            .getDocuments()

        return snapshot.documents.map(\.documentID)
        #else
        return []
        #endif
    }

    func fetchFollowing(userID: User.ID) async throws -> [User.ID] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("following")
            .getDocuments()

        return snapshot.documents.map(\.documentID)
        #else
        return []
        #endif
    }

    func fetchFollowerCount(userID: User.ID) async throws -> Int {
        try await fetchUser(id: userID)?.followerCount ?? 0
    }

    func fetchFollowingCount(userID: User.ID) async throws -> Int {
        try await fetchUser(id: userID)?.followingCount ?? 0
    }

    private func user(from data: [String: Any], id: String) -> User {
        let displayName = data["displayName"] as? String ?? "Munchii User"
        let providerValue = data["authProvider"] as? String

        return User(
            id: id,
            displayName: displayName,
            username: data["username"] as? String ?? "@\(id.prefix(8))",
            publicUsername: data["publicUsername"] as? String,
            publicUsernameLowercase: data["publicUsernameLowercase"] as? String,
            preferredLanguage: (data["preferredLanguage"] as? String).flatMap(AppLanguage.init(rawValue:)),
            email: data["email"] as? String,
            bio: data["bio"] as? String ?? "",
            avatarInitials: data["avatarInitials"] as? String ?? initials(from: displayName),
            avatarPlaceholderIdentifier: data["avatarPlaceholderIdentifier"] as? String,
            profileImageURL: data["profileImageURL"] as? String,
            authProvider: providerValue.flatMap(AuthProvider.init(rawValue:)),
            hasCompletedOnboarding: (data["onboardingCompleted"] as? Bool)
                ?? (data["hasCompletedOnboarding"] as? Bool)
                ?? false,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? data["createdAt"] as? Date,
            postCount: data["postCount"] as? Int ?? 0,
            followerCount: data["followerCount"] as? Int ?? 0,
            followingCount: data["followingCount"] as? Int ?? 0
        )
    }

    private func data(from user: User) -> [String: Any] {
        var data: [String: Any] = [
            "id": user.id,
            "displayName": user.displayName,
            "username": user.username,
            "bio": user.bio,
            "avatarInitials": user.avatarInitials,
            "avatarPlaceholderIdentifier": user.avatarPlaceholderIdentifier,
            "hasCompletedOnboarding": user.hasCompletedOnboarding,
            "onboardingCompleted": user.hasCompletedOnboarding,
            "postCount": user.postCount,
            "followerCount": user.followerCount,
            "followingCount": user.followingCount
        ]

        if let email = user.email {
            data["email"] = email
        }

        if let publicUsername = user.publicUsername {
            data["publicUsername"] = publicUsername
        }

        if let publicUsernameLowercase = user.publicUsernameLowercase {
            data["publicUsernameLowercase"] = publicUsernameLowercase
        }

        if let preferredLanguage = user.preferredLanguage {
            data["preferredLanguage"] = preferredLanguage.rawValue
        }

        if let profileImageURL = user.profileImageURL {
            data["profileImageURL"] = profileImageURL
        }

        if let authProvider = user.authProvider {
            data["authProvider"] = authProvider.rawValue
        }

        return data
    }

    private func normalize(_ username: String) -> String {
        let trimmed = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
    }

    private func initials(from name: String) -> String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let value = parts.map(String.init).joined().uppercased()
        return value.isEmpty ? "PU" : value
    }
}
