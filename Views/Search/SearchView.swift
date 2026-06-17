import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: SearchViewModel

    init(viewModel: SearchViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? SearchViewModel())
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                    header
                    searchControls

                    SearchResultsView(
                        scope: viewModel.selectedScope,
                        posts: viewModel.posts,
                        users: viewModel.users,
                        isLoading: viewModel.isLoading,
                        hasSearched: viewModel.hasSearched,
                        errorMessage: viewModel.errorMessage,
                        isFollowing: viewModel.isFollowing,
                        postDestination: { post in
                            PostDetailView(
                                viewModel: viewModel.makePostDetailViewModel(
                                    for: post,
                                    currentUser: appState.currentUser
                                )
                            )
                        },
                        profileDestination: { user in
                            ProfileView(
                                viewModel: ProfileViewModel(
                                    user: user,
                                    postService: activePostService,
                                    cookbookService: activeCookbookService,
                                    userService: activeUserService,
                                    currentUser: appState.currentUser,
                                    currentUserID: appState.currentUser?.id
                                ),
                                isCurrentUserProfile: false
                            )
                            .environmentObject(appState)
                        },
                        onToggleFollow: toggleFollow
                    )
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.lg)
            }
        }
        .navigationTitle(strings.searchTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.updateLanguage(appState.selectedLanguage)
            viewModel.updateFollowingUserIDs(appState.followingUserIDs)
        }
        .task(id: searchTaskID) {
            try? await Task.sleep(nanoseconds: 300_000_000)
            await viewModel.search(currentUserID: appState.currentUser?.id)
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
            MunchiiTag(title: strings.genericSearch, foreground: AppColors.primary, background: AppColors.greenSoft)

            Text(strings.searchHeaderTitle)
                .appText(AppTypography.sectionTitle)

            Text(strings.searchHeaderSubtitle)
                .appText(AppTypography.body, color: AppColors.textSecondary)
        }
        .padding(.horizontal, AppSpacing.xs)
    }

    private var searchControls: some View {
        VStack(spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppColors.textSecondary)

                TextField(strings.searchPlaceholder, text: $viewModel.query)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
            }
            .padding(.horizontal, AppSpacing.md)
            .frame(minHeight: 52)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            }

            Picker(strings.searchTitle, selection: $viewModel.selectedScope) {
                ForEach(SearchScope.allCases) { scope in
                    Text(scope == .recipes ? strings.searchScopeRecipes : strings.searchScopePeople).tag(scope)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var searchTaskID: String {
        "\(viewModel.selectedScope.rawValue)-\(viewModel.query)"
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

struct SearchView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                SearchView(viewModel: .previewRecipes)
            }
            .previewDisplayName("Recipes")

            NavigationStack {
                SearchView(viewModel: .previewPeople)
            }
            .previewDisplayName("People")
        }
        .environmentObject(AppState.previewOnboarded)
        .environmentObject(AppServices.mock)
    }
}
