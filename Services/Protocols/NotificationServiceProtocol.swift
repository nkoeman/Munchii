import Foundation

protocol NotificationServiceProtocol: AnyObject {
    func fetchNotifications(forUserID userID: User.ID, limit: Int) async throws -> [AppNotification]
    func fetchUnreadCount(forUserID userID: User.ID) async throws -> Int
    func createNotification(_ notification: AppNotification) async throws
    func markAsRead(notificationID: AppNotification.ID, forUserID userID: User.ID) async throws
    func markAllAsRead(forUserID userID: User.ID) async throws
    func deleteNotification(notificationID: AppNotification.ID, forUserID userID: User.ID) async throws
}
