import SwiftUI

struct FeedView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: FeedViewModel
    @State private var selectedPostID: RecipePost.ID?
    @State private var isShowingPostDetail = false

    init(viewModel: FeedViewModel = FeedViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppSpacing.xl) {
                        feedHeader

                        if let errorMessage = viewModel.errorMessage, !viewModel.isLoading {
                            ValidationMessageView(message: errorMessage)
                        }

                        if viewModel.isLoading {
                            ForEach(0..<3, id: \.self) { _ in
                                FeedLoadingCardView()
                            }
                        } else if viewModel.posts.isEmpty {
                            FeedEmptyStateView()
                        } else {
                            ForEach(viewModel.posts) { post in
                                PostCardView(
                                    post: post,
                                    onLike: {
                                        viewModel.toggleLike(for: post)
                                    },
                                    onComment: {
                                        selectedPostID = post.id
                                        isShowingPostDetail = true
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, AppSpacing.lg)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        NotificationsView(
                            viewModel: NotificationsViewModel(
                                notificationService: activeNotificationService
                            )
                        )
                        .environmentObject(appState)
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "bell")
                                .font(.system(size: 16, weight: .regular))

                            if appState.unreadNotificationCount > 0 {
                                Circle()
                                    .fill(AppColors.accent)
                                    .frame(width: 7, height: 7)
                                    .offset(x: 4, y: -4)
                            }
                        }
                    }
                    .accessibilityLabel(strings.exploreNotificationsLabel)
                    .accessibilityValue(appState.unreadNotificationCount > 0 ? strings.unreadNotifications(appState.unreadNotificationCount) : strings.noUnreadNotifications)

                    NavigationLink {
                        UserSearchView()
                            .environmentObject(appState)
                            .environmentObject(services)
                    } label: {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 16, weight: .regular))
                    }
                    .accessibilityLabel(strings.findCooks)
                }
            }
            .navigationDestination(isPresented: $isShowingPostDetail) {
                if let selectedPostID,
                   let post = viewModel.posts.first(where: { $0.id == selectedPostID }) {
                    PostDetailView(
                        viewModel: viewModel.makePostDetailViewModel(
                            for: post,
                            currentUser: appState.currentUser
                        )
                    )
                }
            }
            .onAppear {
                viewModel.updateCurrentUser(appState.currentUser)
                viewModel.updateFollowingUserIDs(appState.followingUserIDs)
                viewModel.loadPostsIfNeeded()
                Task {
                    await appState.refreshUnreadNotificationCount()
                }
            }
            .onReceive(appState.$followingUserIDs) { followingUserIDs in
                viewModel.updateFollowingUserIDs(followingUserIDs)
                viewModel.loadPosts()
            }
        }
    }

    private var feedHeader: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Today on Munchii")
                .appText(AppTypography.sectionTitle)

            Text("Seasonal recipes, quiet details, and small rituals from your circle.")
                .appText(AppTypography.body, color: AppColors.textSecondary)
        }
        .padding(.horizontal, AppSpacing.xs)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var activeNotificationService: NotificationServiceProtocol {
        appState.isDemoSession ? MockNotificationService.shared : services.notificationService
    }
}

struct FeedView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            FeedView(viewModel: .previewLoaded)
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Loaded")

            FeedView(viewModel: .previewEmpty)
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Empty")

            FeedView(viewModel: .previewLoading)
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Loading")
        }
    }
}
