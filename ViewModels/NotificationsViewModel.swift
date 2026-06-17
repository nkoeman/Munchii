import Foundation

@MainActor
final class NotificationsViewModel: ObservableObject {
    @Published private(set) var notifications: [AppNotification] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let notificationService: NotificationServiceProtocol
    private let limit = 50
    private var language: AppLanguage = .english

    init(
        notificationService: NotificationServiceProtocol = MockNotificationService.shared,
        notifications: [AppNotification]? = nil,
        isLoading: Bool = false
    ) {
        self.notificationService = notificationService
        self.isLoading = isLoading
        self.notifications = notifications ?? []
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    var unreadCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    func loadNotifications(for userID: User.ID?) async {
        guard let userID else { return }

        isLoading = true
        errorMessage = nil

        do {
            notifications = try await notificationService.fetchNotifications(forUserID: userID, limit: limit)
        } catch {
            errorMessage = AppStrings(language: language).notificationsLoadError
        }

        isLoading = false
    }

    func markAsRead(_ notification: AppNotification) async {
        guard !notification.isRead else { return }

        if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
            notifications[index].isRead = true
        }

        do {
            try await notificationService.markAsRead(
                notificationID: notification.id,
                forUserID: notification.recipientUserID
            )
        } catch {
            errorMessage = AppStrings(language: language).notificationUpdateError
        }
    }

    func markAllAsRead(for userID: User.ID?) async {
        guard let userID else { return }

        notifications = notifications.map { notification in
            var updatedNotification = notification
            updatedNotification.isRead = true
            return updatedNotification
        }

        do {
            try await notificationService.markAllAsRead(forUserID: userID)
        } catch {
            errorMessage = AppStrings(language: language).notificationsBulkUpdateError
        }
    }
}

extension NotificationsViewModel {
    static var previewLoaded: NotificationsViewModel {
        let currentUser = MockDataService.shared.currentUser()
        let actors = FeedService.shared.feedPosts().map(\.author)

        return NotificationsViewModel(
            notifications: [
                AppNotification(
                    type: .follow,
                    recipientUserID: currentUser.id,
                    actorUserID: actors[0].id,
                    actorDisplayName: actors[0].displayName,
                    actorAvatarInitials: actors[0].avatarInitials
                ),
                AppNotification(
                    type: .like,
                    recipientUserID: currentUser.id,
                    actorUserID: actors[1].id,
                    actorDisplayName: actors[1].displayName,
                    actorAvatarInitials: actors[1].avatarInitials,
                    targetPostID: "preview-post",
                    recipeTitle: "Sourdough with Herbed Mushrooms",
                    isRead: true
                ),
                AppNotification(
                    type: .comment,
                    recipientUserID: currentUser.id,
                    actorUserID: actors[2].id,
                    actorDisplayName: actors[2].displayName,
                    actorAvatarInitials: actors[2].avatarInitials,
                    targetPostID: "preview-post",
                    previewText: "This looks beautiful for a slow Sunday lunch."
                )
            ]
        )
    }

    static var previewEmpty: NotificationsViewModel {
        NotificationsViewModel(notifications: [])
    }
}
