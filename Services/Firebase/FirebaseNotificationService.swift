import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebaseNotificationService: NotificationServiceProtocol {
    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func fetchNotifications(forUserID userID: User.ID, limit: Int) async throws -> [AppNotification] {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("notifications")
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents.compactMap { notification(from: $0, recipientUserID: userID) }
        #else
        return []
        #endif
    }

    func fetchUnreadCount(forUserID userID: User.ID) async throws -> Int {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("notifications")
            .whereField("isRead", isEqualTo: false)
            .getDocuments()

        return snapshot.documents.count
        #else
        return 0
        #endif
    }

    func createNotification(_ notification: AppNotification) async throws {
        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(notification.recipientUserID)
            .collection("notifications")
            .document(notification.id)
            .setData(data(from: notification), merge: true)
        #endif
    }

    func markAsRead(notificationID: AppNotification.ID, forUserID userID: User.ID) async throws {
        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(userID)
            .collection("notifications")
            .document(notificationID)
            .setData([
                "isRead": true,
                "readAt": FieldValue.serverTimestamp()
            ], merge: true)
        #endif
    }

    func markAllAsRead(forUserID userID: User.ID) async throws {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("users")
            .document(userID)
            .collection("notifications")
            .whereField("isRead", isEqualTo: false)
            .getDocuments()

        let batch = database.batch()

        for document in snapshot.documents {
            batch.setData([
                "isRead": true,
                "readAt": FieldValue.serverTimestamp()
            ], forDocument: document.reference, merge: true)
        }

        try await batch.commit()
        #endif
    }

    func deleteNotification(notificationID: AppNotification.ID, forUserID userID: User.ID) async throws {
        #if canImport(FirebaseFirestore)
        try await database
            .collection("users")
            .document(userID)
            .collection("notifications")
            .document(notificationID)
            .delete()
        #endif
    }

    #if canImport(FirebaseFirestore)
    private func notification(from document: QueryDocumentSnapshot, recipientUserID: User.ID) -> AppNotification? {
        let data = document.data()

        guard
            let typeValue = data["type"] as? String,
            let type = AppNotificationType(rawValue: typeValue),
            let actorUserID = data["actorUserID"] as? String,
            let actorDisplayName = data["actorDisplayName"] as? String,
            let actorAvatarInitials = data["actorAvatarInitials"] as? String
        else {
            return nil
        }

        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
            ?? data["createdAt"] as? Date
            ?? Date()

        return AppNotification(
            id: data["id"] as? String ?? document.documentID,
            type: type,
            recipientUserID: data["recipientUserID"] as? String ?? recipientUserID,
            actorUserID: actorUserID,
            actorDisplayName: actorDisplayName,
            actorAvatarInitials: actorAvatarInitials,
            actorProfileImageURL: data["actorProfileImageURL"] as? String,
            targetPostID: data["targetPostID"] as? String,
            targetCommentID: data["targetCommentID"] as? String,
            recipeTitle: data["recipeTitle"] as? String,
            previewText: data["previewText"] as? String,
            createdAt: createdAt,
            isRead: data["isRead"] as? Bool ?? false
        )
    }

    private func data(from notification: AppNotification) -> [String: Any] {
        var data: [String: Any] = [
            "id": notification.id,
            "type": notification.type.rawValue,
            "recipientUserID": notification.recipientUserID,
            "actorUserID": notification.actorUserID,
            "actorDisplayName": notification.actorDisplayName,
            "actorAvatarInitials": notification.actorAvatarInitials,
            "createdAt": Timestamp(date: notification.createdAt),
            "isRead": notification.isRead
        ]

        if let actorProfileImageURL = notification.actorProfileImageURL {
            data["actorProfileImageURL"] = actorProfileImageURL
        }

        if let targetPostID = notification.targetPostID {
            data["targetPostID"] = targetPostID
        }

        if let targetCommentID = notification.targetCommentID {
            data["targetCommentID"] = targetCommentID
        }

        if let recipeTitle = notification.recipeTitle {
            data["recipeTitle"] = recipeTitle
        }

        if let previewText = notification.previewText {
            data["previewText"] = previewText
        }

        return data
    }
    #endif
}
