import SwiftUI

struct ExploreView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: ExploreViewModel
    @State private var selectedPost: RecipePost?
    @State private var isShowingPostDetail = false
    @State private var attributionErrorMessage: String?

    init(viewModel: ExploreViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? ExploreViewModel())
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppSpacing.xl) {
                        headerBar

                        if let errorMessage = attributionErrorMessage ?? viewModel.errorMessage, !viewModel.isLoading {
                            ValidationMessageView(message: errorMessage)
                        }

                        if let statusMessage = viewModel.statusMessage, !viewModel.isLoading {
                            ValidationMessageView(message: statusMessage, isSuccess: true)
                        }

                        if viewModel.isLoading {
                            ForEach(0..<3, id: \.self) { _ in
                                FeedLoadingCardView()
                            }
                        } else if viewModel.posts.isEmpty {
                            emptyState
                        } else {
                            ForEach(viewModel.posts) { post in
                                PostCardView(
                                    post: post,
                                    language: appState.selectedLanguage,
                                    onLike: {
                                        viewModel.toggleLike(for: post)
                                    },
                                    onSave: post.isOwned(by: appState.currentUser?.id) ? nil : {
                                        viewModel.toggleSaved(for: post)
                                    },
                                    onOpenOriginalRecipe: {
                                        openPostDetail(forID: post.originalRecipeID)
                                    },
                                    onComment: {
                                        selectedPost = post
                                        isShowingPostDetail = true
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.pageHorizontal)
                    .padding(.vertical, AppSpacing.pageVertical)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $isShowingPostDetail) {
                if let selectedPost {
                    PostDetailView(
                        viewModel: viewModel.makePostDetailViewModel(
                            for: selectedPost,
                            currentUser: appState.currentUser
                        )
                    )
                }
            }
            .onAppear {
                viewModel.updateLanguage(appState.selectedLanguage)
                viewModel.updateCurrentUser(appState.currentUser)
                viewModel.updateFollowingUserIDs(appState.followingUserIDs)
                viewModel.loadPostsIfNeeded()
                viewModel.refreshSavedState()
                viewModel.refreshNotificationsIfNeeded(appState: appState)
                attributionErrorMessage = nil
            }
            .onReceive(appState.$followingUserIDs) { followingUserIDs in
                viewModel.updateFollowingUserIDs(followingUserIDs)
                viewModel.loadPosts()
            }
            .onReceive(appState.$currentUser) { currentUser in
                viewModel.updateCurrentUser(currentUser)
                viewModel.refreshSavedState()
            }
            .onReceive(appState.$selectedLanguage) { language in
                viewModel.updateLanguage(language)
            }
        }
    }

    private var emptyState: some View {
        EmptyStateView(
            systemImage: "sparkles",
            title: strings.exploreEmptyTitle,
            message: strings.exploreEmptyMessage
        )
    }

    private var headerBar: some View {
        HStack(spacing: AppSpacing.md) {
            NavigationLink {
                SearchView(
                    viewModel: SearchViewModel(
                        searchService: activeSearchService,
                        postService: activePostService,
                        cookbookService: activeCookbookService
                    )
                )
                .environmentObject(appState)
                .environmentObject(services)
            } label: {
                MainHeaderButton(symbol: "magnifyingglass")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(strings.exploreSearchLabel)

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                NavigationLink {
                    NotificationsView(
                        viewModel: NotificationsViewModel(
                            notificationService: activeNotificationService
                        )
                    )
                    .environmentObject(appState)
                } label: {
                    ZStack(alignment: .topTrailing) {
                        MainHeaderButton(symbol: "bell")

                        if appState.unreadNotificationCount > 0 {
                            Circle()
                                .fill(AppColors.accentRed)
                                .frame(width: 8, height: 8)
                                .offset(x: 3, y: -3)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.exploreNotificationsLabel)
                        .accessibilityValue(appState.unreadNotificationCount > 0 ? strings.unreadNotifications(appState.unreadNotificationCount) : strings.noUnreadNotifications)

                NavigationLink {
                    profileDestination
                } label: {
                    MainHeaderProfileButton(user: appState.currentUser)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.genericProfile)
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private func openPostDetail(forID postID: RecipePost.ID?) {
        guard let postID else { return }

        Task {
            let loadedPost = await viewModel.fetchPost(withID: postID)
            await MainActor.run {
                if let loadedPost {
                    attributionErrorMessage = nil
                    selectedPost = loadedPost
                    isShowingPostDetail = true
                } else {
                    attributionErrorMessage = strings.cookedFromOpenError
                }
            }
        }
    }

    private var activeSearchService: SearchServiceProtocol {
        appState.isDemoSession ? MockSearchService() : services.searchService
    }

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeNotificationService: NotificationServiceProtocol {
        appState.isDemoSession ? MockNotificationService.shared : services.notificationService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }

    private var profileDestination: some View {
        ProfileView(
            viewModel: ProfileViewModel(
                postService: activePostService,
                cookbookService: activeCookbookService,
                storageService: activeStorageService,
                userService: activeUserService,
                currentUser: appState.currentUser,
                currentUserID: appState.currentUser?.id
            )
        )
        .environmentObject(appState)
    }
    private var activeStorageService: StorageServiceProtocol {
        appState.isDemoSession ? MockStorageService() : services.storageService
    }

    private var activeUserService: UserServiceProtocol {
        appState.isDemoSession ? MockUserService() : services.userService
    }
}

struct ExploreView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ExploreView(viewModel: .previewLoaded)
                .previewDisplayName("Loaded")

            ExploreView(viewModel: .previewEmpty)
                .previewDisplayName("Empty")

            ExploreView(viewModel: .previewLoading)
                .previewDisplayName("Loading")
        }
        .environmentObject(AppState.previewOnboarded)
        .environmentObject(AppServices.mock)
    }
}
