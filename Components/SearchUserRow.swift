import SwiftUI

struct SearchUserRow<Destination: View>: View {
    @EnvironmentObject private var appState: AppState
    let user: User
    let isFollowing: Bool
    @ViewBuilder var destination: () -> Destination
    var onToggleFollow: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            NavigationLink {
                destination()
            } label: {
                HStack(spacing: AppSpacing.sm) {
                    AvatarView(initials: user.avatarInitials, size: 48)

                    VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                        Text(user.displayName)
                            .appText(AppTypography.bodyEmphasis)

                        Text(user.displayUsername)
                            .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Spacer(minLength: 0)

            Button(action: onToggleFollow) {
                Text(isFollowing ? strings.following : strings.follow)
                    .font(AppTypography.captionEmphasis)
                    .foregroundStyle(isFollowing ? AppColors.primary : Color.white)
                    .frame(minWidth: 88, minHeight: 44)
                    .background(isFollowing ? AppColors.greenSoft : AppColors.primary)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
                    .overlay {
                        if isFollowing {
                            RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                                .stroke(AppColors.primary.opacity(0.25), lineWidth: 1)
                        }
                    }
            }
            .accessibilityLabel(isFollowing ? "\(strings.following) \(user.displayName)" : "\(strings.follow) \(user.displayName)")
        }
        .contentShape(Rectangle())
        .padding(.vertical, AppSpacing.xs)
        .accessibilityElement(children: .contain)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct SearchUserRow_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            SearchUserRow(
                user: FeedService.shared.feedPosts()[0].author,
                isFollowing: false,
                destination: {
                    Text("Profile")
                },
                onToggleFollow: {}
            )
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
        }
    }
}
