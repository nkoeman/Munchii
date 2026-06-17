import SwiftUI

struct NotificationRowView: View {
    @EnvironmentObject private var appState: AppState
    let notification: AppNotification

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.sm) {
            AvatarView(initials: notification.actorAvatarInitials, size: 46, showsRing: notification.type == .follow)

            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xs) {
                    Text(strings.notificationMessage(type: notification.type, actorName: notification.actorDisplayName))
                        .appText(AppTypography.bodyEmphasis)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: AppSpacing.xs)

                    if !notification.isRead {
                        Circle()
                            .fill(AppColors.primary)
                            .frame(width: 8, height: 8)
                            .accessibilityLabel(strings.unreadLabel)
                    }
                }

                if let recipeTitle = notification.recipeTitle {
                    Text(recipeTitle)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                        .lineLimit(1)
                }

                if let previewText = notification.previewText {
                    Text(previewText)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
                        .lineLimit(2)
                }

                Text(relativeTimestamp)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
            }

            badge
        }
        .padding(AppSpacing.md)
        .background(notification.isRead ? Color.white : AppColors.creamSoft)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous)
                .stroke(AppColors.divider, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(notification.isRead ? strings.readLabel : strings.unreadLabel)
    }

    private var badge: some View {
        Circle()
            .fill(badgeColor)
            .frame(width: 12, height: 12)
            .padding(.top, 4)
            .opacity(notification.isRead ? 0.45 : 1)
            .accessibilityHidden(true)
    }

    private var badgeColor: Color {
        switch notification.type {
        case .follow:
            return AppColors.primary
        case .like:
            return AppColors.accentRed
        case .comment:
            return AppColors.accentWarm
        }
    }

    private var relativeTimestamp: String {
        strings.relativeTimestamp(since: notification.createdAt)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct NotificationRowView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: AppSpacing.md) {
            NotificationRowView(notification: NotificationsViewModel.previewLoaded.notifications[0])
            NotificationRowView(notification: NotificationsViewModel.previewLoaded.notifications[1])
        }
        .environmentObject(AppState.previewOnboarded)
        .padding()
        .background(AppColors.background)
    }
}
