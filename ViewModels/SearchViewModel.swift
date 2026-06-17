import Foundation

enum SearchScope: String, CaseIterable, Identifiable {
    case recipes = "Recipes"
    case people = "People"

    var id: String { rawValue }
}

final class SearchViewModel: ObservableObject {
    @Published var query = ""
    @Published var selectedScope: SearchScope = .recipes
    @Published private(set) var posts: [RecipePost] = []
    @Published private(set) var users: [User] = []
    @Published private(set) var followingUserIDs: Set<User.ID> = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasSearched = false
    @Published private(set) var errorMessage: String?

    private let searchService: SearchServiceProtocol
    private let postService: PostServiceProtocol
    private let cookbookService: CookbookServiceProtocol
    private let limit = 30
    private var language: AppLanguage = .english

    init(
        searchService: SearchServiceProtocol = MockSearchService(),
        postService: PostServiceProtocol = FeedService.shared,
        cookbookService: CookbookServiceProtocol = MockCookbookService()
    ) {
        self.searchService = searchService
        self.postService = postService
        self.cookbookService = cookbookService
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    @MainActor
    func updateFollowingUserIDs(_ userIDs: [User.ID]) {
        followingUserIDs = Set(userIDs)
    }

    @MainActor
    func search(currentUserID: User.ID?) async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)

        isLoading = true
        errorMessage = nil

        do {
            switch selectedScope {
            case .recipes:
                posts = try await searchService.searchPosts(query: trimmedQuery, limit: limit)
                users = []
            case .people:
                users = try await searchService.searchUsers(
                    query: trimmedQuery,
                    excluding: currentUserID,
                    limit: limit
                )
                posts = []
            }

            hasSearched = true
        } catch {
            posts = []
            users = []
            errorMessage = AppStrings(language: language).searchError
            hasSearched = true
        }

        isLoading = false
    }

    @MainActor
    func isFollowing(_ user: User) -> Bool {
        followingUserIDs.contains(user.id)
    }

    @MainActor
    func applyFollowState(_ following: Bool, for user: User) {
        if following {
            followingUserIDs.insert(user.id)
        } else {
            followingUserIDs.remove(user.id)
        }

        guard let index = users.firstIndex(where: { $0.id == user.id }) else { return }
        users[index] = users[index].updatedFollowerCounts(followerDelta: following ? 1 : -1)
    }

    @MainActor
    func makePostDetailViewModel(for post: RecipePost, currentUser: User?) -> PostDetailViewModel {
        PostDetailViewModel(
            post: post,
            currentUser: currentUser,
            postService: postService,
            cookbookService: cookbookService
        )
    }
}

extension SearchViewModel {
    static var previewRecipes: SearchViewModel {
        let viewModel = SearchViewModel()
        viewModel.query = "tomato"
        viewModel.posts = Array(FeedService.shared.feedPosts().prefix(3))
        viewModel.hasSearched = true
        return viewModel
    }

    static var previewPeople: SearchViewModel {
        let viewModel = SearchViewModel()
        viewModel.selectedScope = .people
        viewModel.query = "mara"
        viewModel.users = Array(Dictionary(grouping: FeedService.shared.feedPosts().map(\.author), by: \.id).compactMap { $0.value.first }.prefix(3))
        viewModel.hasSearched = true
        return viewModel
    }
}
