import SwiftUI

struct ProfileHeaderView: View {
    @EnvironmentObject private var appState: AppState
    let user: User

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            AvatarView(initials: user.avatarInitials, size: 110, showsRing: true)

            VStack(spacing: AppSpacing.xxs) {
                Text(user.displayName)
                    .appText(AppTypography.largeTitle)
                    .multilineTextAlignment(.center)

                MunchiiTag(title: user.displayUsername)
            }

            Text(user.bio.isEmpty ? strings.profileBioFallback : user.bio)
                .appText(AppTypography.body, color: AppColors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, AppSpacing.lg)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, AppSpacing.sm)
        .accessibilityElement(children: .combine)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct ProfileHeaderView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileHeaderView(user: MockDataService.shared.currentUser())
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
