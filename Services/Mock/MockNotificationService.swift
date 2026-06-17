import Foundation

final class MockNotificationService: NotificationServiceProtocol {
    static let shared = MockNotificationService()

    private var notificationsByUserID: [User.ID: [AppNotification]]

    init(notificationsByUserID: [User.ID: [AppNotification]] = [:]) {
        self.notificationsByUserID = notificationsByUserID
    }

    func fetchNotifications(forUserID userID: User.ID, limit: Int) async throws -> [AppNotification] {
        Array(
            (notificationsByUserID[userID] ?? [])
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(limit)
        )
    }

    func fetchUnreadCount(forUserID userID: User.ID) async throws -> Int {
        (notificationsByUserID[userID] ?? []).filter { !$0.isRead }.count
    }

    func createNotification(_ notification: AppNotification) async throws {
        var notifications = notificationsByUserID[notification.recipientUserID] ?? []

        if let existingIndex = notifications.firstIndex(where: { $0.id == notification.id }) {
            notifications[existingIndex] = notification
        } else {
            notifications.insert(notification, at: 0)
        }

        notificationsByUserID[notification.recipientUserID] = notifications
    }

    func markAsRead(notificationID: AppNotification.ID, forUserID userID: User.ID) async throws {
        guard var notifications = notificationsByUserID[userID],
              let index = notifications.firstIndex(where: { $0.id == notificationID })
        else {
            return
        }

        notifications[index].isRead = true
        notificationsByUserID[userID] = notifications
    }

    func markAllAsRead(forUserID userID: User.ID) async throws {
        notificationsByUserID[userID] = (notificationsByUserID[userID] ?? []).map { notification in
            var updatedNotification = notification
            updatedNotification.isRead = true
            return updatedNotification
        }
    }

    func deleteNotification(notificationID: AppNotification.ID, forUserID userID: User.ID) async throws {
        notificationsByUserID[userID]?.removeAll { $0.id == notificationID }
    }
}
