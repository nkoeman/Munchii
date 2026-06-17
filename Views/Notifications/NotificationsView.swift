import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: NotificationsViewModel

    init(viewModel: NotificationsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.md) {
                    if let errorMessage = viewModel.errorMessage {
                        ValidationMessageView(message: errorMessage)
                    }

                    if viewModel.isLoading {
                        FeedLoadingCardView()
                    } else if viewModel.notifications.isEmpty {
                        emptyState
                    } else {
                        groupedNotifications
                    }
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.lg)
            }
        }
        .navigationTitle(strings.notificationsTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.unreadCount > 0 {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(strings.notificationsMarkRead) {
                        Task {
                            await viewModel.markAllAsRead(for: appState.currentUser?.id)
                            await appState.refreshUnreadNotificationCount()
                        }
                    }
                    .font(AppTypography.captionEmphasis)
                    .foregroundStyle(AppColors.primary)
                }
            }
        }
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
            await viewModel.loadNotifications(for: appState.currentUser?.id)
            await appState.refreshUnreadNotificationCount()
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
    }

    @ViewBuilder
    private var groupedNotifications: some View {
        if !todayNotifications.isEmpty {
            notificationSection(title: strings.notificationsToday, notifications: todayNotifications)
        }

        if !earlierNotifications.isEmpty {
            notificationSection(title: strings.notificationsEarlier, notifications: earlierNotifications)
        }
    }

    private func notificationSection(title: String, notifications: [AppNotification]) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text(title)
                .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)
                .padding(.horizontal, AppSpacing.xs)

            ForEach(notifications) { notification in
                Button {
                    Task {
                        await viewModel.markAsRead(notification)
                        await appState.refreshUnreadNotificationCount()
                    }
                } label: {
                    NotificationRowView(notification: notification)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var emptyState: some View {
        EmptyStateView(
            systemImage: "bell",
            title: strings.notificationsEmptyTitle,
            message: strings.notificationsEmptyMessage
        )
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var todayNotifications: [AppNotification] {
        let calendar = Calendar.current
        return viewModel.notifications.filter { calendar.isDateInToday($0.createdAt) }
    }

    private var earlierNotifications: [AppNotification] {
        let calendar = Calendar.current
        return viewModel.notifications.filter { !calendar.isDateInToday($0.createdAt) }
    }
}

struct NotificationsView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                NotificationsView(viewModel: .previewLoaded)
                    .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Loaded")

            NavigationStack {
                NotificationsView(viewModel: .previewEmpty)
                    .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Empty")
        }
    }
}
