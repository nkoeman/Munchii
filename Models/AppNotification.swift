import Foundation

enum AppNotificationType: String, Codable {
    case follow
    case like
    case comment
}

struct AppNotification: Identifiable, Equatable, Codable {
    let id: String
    let type: AppNotificationType
    let recipientUserID: User.ID
    let actorUserID: User.ID
    let actorDisplayName: String
    let actorAvatarInitials: String
    let actorProfileImageURL: String?
    let targetPostID: RecipePost.ID?
    let targetCommentID: Comment.ID?
    let recipeTitle: String?
    let previewText: String?
    let createdAt: Date
    var isRead: Bool

    init(
        id: String = UUID().uuidString,
        type: AppNotificationType,
        recipientUserID: User.ID,
        actorUserID: User.ID,
        actorDisplayName: String,
        actorAvatarInitials: String,
        actorProfileImageURL: String? = nil,
        targetPostID: RecipePost.ID? = nil,
        targetCommentID: Comment.ID? = nil,
        recipeTitle: String? = nil,
        previewText: String? = nil,
        createdAt: Date = Date(),
        isRead: Bool = false
    ) {
        self.id = id
        self.type = type
        self.recipientUserID = recipientUserID
        self.actorUserID = actorUserID
        self.actorDisplayName = actorDisplayName
        self.actorAvatarInitials = actorAvatarInitials
        self.actorProfileImageURL = actorProfileImageURL
        self.targetPostID = targetPostID
        self.targetCommentID = targetCommentID
        self.recipeTitle = recipeTitle
        self.previewText = previewText
        self.createdAt = createdAt
        self.isRead = isRead
    }

    var message: String {
        switch type {
        case .follow:
            return "\(actorDisplayName) followed you"
        case .like:
            return "\(actorDisplayName) liked your dish"
        case .comment:
            return "\(actorDisplayName) commented on your recipe"
        }
    }
}
