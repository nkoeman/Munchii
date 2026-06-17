import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: ProfileViewModel
    private let isCurrentUserProfile: Bool

    init(viewModel: ProfileViewModel = ProfileViewModel(), isCurrentUserProfile: Bool = true) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.isCurrentUserProfile = isCurrentUserProfile
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppSpacing.xl) {
                        ProfileHeaderView(user: profileUser)
                        statsRow
                        if isCurrentUserProfile {
                            editProfileLink
                            signOutButton
                            cookedSection
                        } else {
                            followButton
                        }
                    }
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.updateLanguage(appState.selectedLanguage)
                if isCurrentUserProfile {
                    viewModel.updateUser(profileUser)
                }
                viewModel.updateCurrentUser(appState.currentUser)
                Task {
                    await viewModel.loadRelationship(currentUserID: appState.currentUser?.id)
                    if isCurrentUserProfile {
                        await viewModel.loadCookedRecipes(for: appState.currentUser?.id)
                    }
                }
            }
            .onReceive(appState.$currentUser) { user in
                if let user, isCurrentUserProfile {
                    viewModel.updateUser(user)
                }
            }
            .onReceive(appState.$selectedLanguage) { language in
                viewModel.updateLanguage(language)
            }
        }
    }

    private var profileUser: User {
        isCurrentUserProfile ? appState.currentUser ?? viewModel.user : viewModel.user
    }

    private var statsRow: some View {
        HStack(spacing: AppSpacing.xs) {
            StatView(value: "\(profileUser.postCount)", label: strings.profilePosts)
            StatView(value: "\(profileUser.followerCount)", label: strings.profileFollowers)
            StatView(value: "\(profileUser.followingCount)", label: strings.profileFollowing)
        }
        .appCard(padding: AppSpacing.md)
        .accessibilityLabel(profileStatsAccessibilityLabel)
    }

    private var editProfileLink: some View {
        NavigationLink {
            EditProfileView(user: profileUser)
                .environmentObject(appState)
        } label: {
            Label(strings.editProfile, systemImage: "slider.horizontal.3")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(AppSecondaryButtonStyle())
        .accessibilityLabel(strings.editProfile)
    }

    private var signOutButton: some View {
        Button {
            appState.logout()
        } label: {
            Label(strings.signOut, systemImage: "rectangle.portrait.and.arrow.right")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(AppSecondaryButtonStyle())
        .accessibilityLabel(strings.signOut)
    }

    private var followButton: some View {
        Group {
            if viewModel.isFollowing {
                Button {
                    toggleFollow()
                } label: {
                    Label(strings.following, systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppSecondaryButtonStyle())
            } else {
                Button {
                    toggleFollow()
                } label: {
                    Label(strings.follow, systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppPrimaryButtonStyle(isDisabled: viewModel.isLoadingRelationship))
            }
        }
        .disabled(viewModel.isLoadingRelationship)
        .accessibilityLabel(viewModel.isFollowing ? "\(strings.following) \(viewModel.user.displayName)" : "\(strings.follow) \(viewModel.user.displayName)")
    }

    @ViewBuilder
    private var cookedSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            AppSectionHeader(
                title: strings.profileCookedTitle,
                caption: strings.profileCookedCaption
            )

            if viewModel.cookedRecipes.isEmpty {
                EmptyStateView(
                    systemImage: "fork.knife",
                    title: strings.profileCookedEmptyTitle,
                    message: strings.profileCookedEmptyMessage
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.md) {
                        ForEach(viewModel.cookedRecipes) { post in
                            NavigationLink {
                                PostDetailView(
                                    viewModel: viewModel.makePostDetailViewModel(
                                        for: post,
                                        currentUser: appState.currentUser
                                    )
                                )
                            } label: {
                                CookbookRecipeCardView(post: post)
                                    .frame(width: 168)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, AppSpacing.xxs)
                }
            }
        }
    }

    private var profileStatsAccessibilityLabel: String {
        "\(profileUser.postCount) \(strings.profilePosts.lowercased()), \(profileUser.followerCount) \(strings.profileFollowers.lowercased()), \(profileUser.followingCount) \(strings.profileFollowing.lowercased())"
    }

    private func toggleFollow() {
        Task {
            do {
                if viewModel.isFollowing {
                    try await appState.unfollowUser(viewModel.user)
                    await MainActor.run {
                        viewModel.applyFollowState(false)
                    }
                } else {
                    try await appState.followUser(viewModel.user)
                    await MainActor.run {
                        viewModel.applyFollowState(true)
                    }
                }
            } catch {
                await MainActor.run {
                    viewModel.setErrorMessage(strings.profileConnectionError)
                }
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ProfileView(viewModel: .previewWithPosts)
                .environmentObject(AppState.previewOnboarded)
                .previewDisplayName("With Posts")

            ProfileView(viewModel: .previewEmpty)
                .environmentObject(AppState.previewOnboarded)
                .previewDisplayName("Empty")
        }
    }
}
