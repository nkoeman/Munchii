import SwiftUI

struct SearchResultsView<PostDestination: View, ProfileDestination: View>: View {
    @EnvironmentObject private var appState: AppState
    let scope: SearchScope
    let posts: [RecipePost]
    let users: [User]
    let isLoading: Bool
    let hasSearched: Bool
    let errorMessage: String?
    var isFollowing: (User) -> Bool
    var postDestination: (RecipePost) -> PostDestination
    var profileDestination: (User) -> ProfileDestination
    var onToggleFollow: (User) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            if let errorMessage, !isLoading {
                ValidationMessageView(message: errorMessage)
            }

            if isLoading {
                loadingState
            } else {
                switch scope {
                case .recipes:
                    recipeResults
                case .people:
                    peopleResults
                }
            }
        }
    }

    private var loadingState: some View {
        VStack(spacing: AppSpacing.md) {
            ForEach(0..<3, id: \.self) { _ in
                FeedLoadingCardView()
            }
        }
    }

    @ViewBuilder
    private var recipeResults: some View {
        if posts.isEmpty {
            EmptyStateView(
                systemImage: "magnifyingglass",
                title: hasSearched ? strings.searchRecipesEmptyTitle : strings.searchRecipesPromptTitle,
                message: hasSearched ? strings.searchRecipesEmptyMessage : strings.searchRecipesPromptMessage
            )
        } else {
            LazyVGrid(columns: gridColumns, spacing: AppRecipeCardLayout.gridSpacing) {
                ForEach(posts) { post in
                    NavigationLink {
                        postDestination(post)
                    } label: {
                        CookbookRecipeCardView(post: post)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var peopleResults: some View {
        if users.isEmpty {
            EmptyStateView(
                systemImage: "person.2",
                title: hasSearched ? strings.searchPeopleEmptyTitle : strings.searchPeoplePromptTitle,
                message: hasSearched ? strings.searchPeopleEmptyMessage : strings.searchPeoplePromptMessage
            )
        } else {
            VStack(spacing: AppSpacing.sm) {
                ForEach(users) { user in
                    AppCard(padding: AppSpacing.md) {
                        SearchUserRow(
                            user: user,
                            isFollowing: isFollowing(user),
                            destination: {
                                profileDestination(user)
                            },
                            onToggleFollow: {
                                onToggleFollow(user)
                            }
                        )
                    }
                }
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var gridColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: AppRecipeCardLayout.gridSpacing),
            GridItem(.flexible(), spacing: AppRecipeCardLayout.gridSpacing)
        ]
    }
}

struct SearchResultsView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            SearchResultsView(
                scope: .recipes,
                posts: Array(FeedService.shared.feedPosts().prefix(3)),
                users: [],
                isLoading: false,
                hasSearched: true,
                errorMessage: nil,
                isFollowing: { _ in false },
                postDestination: { post in
                    PostDetailView(viewModel: PostDetailViewModel(post: post, currentUser: nil))
                },
                profileDestination: { user in
                    ProfileView(
                        viewModel: ProfileViewModel(user: user, currentUserID: nil),
                        isCurrentUserProfile: false
                    )
                },
                onToggleFollow: { _ in }
            )
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
        }
    }
}
