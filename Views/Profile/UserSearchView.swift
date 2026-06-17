import SwiftUI

struct UserSearchView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: UserSearchViewModel

    init(viewModel: UserSearchViewModel = UserSearchViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.md) {
                    header
                    searchField

                    if let errorMessage = viewModel.errorMessage {
                        ValidationMessageView(message: errorMessage)
                    }

                    if viewModel.isLoading {
                        FeedLoadingCardView()
                    } else if viewModel.users.isEmpty {
                        emptyState
                    } else {
                        ForEach(viewModel.users) { user in
                            UserSearchRowView(
                                user: user,
                                isFollowing: viewModel.isFollowing(user),
                                destination: {
                                    ProfileView(
                                        viewModel: ProfileViewModel(
                                            user: user,
                                            postService: activePostService,
                                            cookbookService: activeCookbookService,
                                            userService: activeUserService,
                                            currentUserID: appState.currentUser?.id
                                        ),
                                        isCurrentUserProfile: false
                                    )
                                    .environmentObject(appState)
                                },
                                onToggleFollow: {
                                    toggleFollow(user)
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.lg)
            }
        }
        .navigationTitle(strings.findCooks)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
            viewModel.updateFollowingUserIDs(appState.followingUserIDs)
            await viewModel.loadUsers(userService: activeUserService, currentUserID: appState.currentUser?.id)
        }
        .task(id: viewModel.query) {
            try? await Task.sleep(nanoseconds: 250_000_000)
            await viewModel.loadUsers(userService: activeUserService, currentUserID: appState.currentUser?.id)
        }
        .onReceive(appState.$followingUserIDs) { followingUserIDs in
            viewModel.updateFollowingUserIDs(followingUserIDs)
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(strings.discoverQuietKitchens)
                .appText(AppTypography.sectionTitle)

            Text(strings.searchPeoplePromptMessage)
                .appText(AppTypography.body, color: AppColors.textSecondary)
        }
        .padding(.horizontal, AppSpacing.xs)
    }

    private var searchField: some View {
        TextField(strings.searchPlaceholder, text: $viewModel.query)
            .textFieldStyle(AppTextFieldStyle())
            .textInputAutocapitalization(.never)
            .disableAutocorrection(true)
    }

    private var emptyState: some View {
        EmptyStateView(
            systemImage: "person.2",
            title: strings.searchPeopleEmptyTitle,
            message: strings.searchPeopleEmptyMessage
        )
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeUserService: UserServiceProtocol {
        appState.isDemoSession ? MockUserService() : services.userService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }

    private func toggleFollow(_ user: User) {
        Task {
            do {
                if viewModel.isFollowing(user) {
                    try await appState.unfollowUser(user)
                    await MainActor.run {
                        viewModel.applyFollowState(false, for: user)
                    }
                } else {
                    try await appState.followUser(user)
                    await MainActor.run {
                        viewModel.applyFollowState(true, for: user)
                    }
                }
            } catch {
                await MainActor.run {
                    viewModel.applyFollowState(viewModel.isFollowing(user), for: user)
                }
            }
        }
    }
}

private struct UserSearchRowView<Destination: View>: View {
    @EnvironmentObject private var appState: AppState
    let user: User
    let isFollowing: Bool
    @ViewBuilder var destination: () -> Destination
    var onToggleFollow: () -> Void

    var body: some View {
        AppCard(padding: AppSpacing.md) {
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

                Button(action: onToggleFollow) {
                    Text(isFollowing ? strings.following : strings.follow)
                        .font(AppTypography.captionEmphasis)
                        .foregroundStyle(isFollowing ? AppColors.textPrimary : AppColors.background)
                        .frame(minWidth: 88, minHeight: 44)
                        .background(isFollowing ? AppColors.elevatedSurface : AppColors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
                        .overlay {
                            if isFollowing {
                                RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                                    .stroke(AppColors.divider, lineWidth: 1)
                            }
                        }
                }
                .accessibilityLabel(isFollowing ? "\(strings.following) \(user.displayName)" : "\(strings.follow) \(user.displayName)")
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct UserSearchView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            UserSearchView(viewModel: .preview)
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
        }
    }
}
