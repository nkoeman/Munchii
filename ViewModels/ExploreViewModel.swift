import Combine
import Foundation

final class ExploreViewModel: ObservableObject {
    @Published private(set) var posts: [RecipePost] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var statusMessage: String?

    private let postService: PostServiceProtocol
    private let cookbookService: CookbookServiceProtocol
    private let observesPostService: Bool
    private let fetchLimit = 30
    private var language: AppLanguage = .english
    private var currentUser: User?
    private var currentUserID: User.ID?
    private var followingUserIDs: [User.ID]
    private var pendingLikePostIDs = Set<RecipePost.ID>()
    private var pendingSavePostIDs = Set<RecipePost.ID>()
    private var cancellables = Set<AnyCancellable>()

    init(
        postService: PostServiceProtocol = FeedService.shared,
        cookbookService: CookbookServiceProtocol = MockCookbookService(),
        currentUser: User? = nil,
        currentUserID: User.ID? = nil,
        followingUserIDs: [User.ID] = [],
        posts: [RecipePost]? = nil,
        isLoading: Bool = false,
        hasLoaded: Bool = false
    ) {
        self.postService = postService
        self.cookbookService = cookbookService
        self.currentUser = currentUser
        self.currentUserID = currentUser?.id ?? currentUserID
        self.followingUserIDs = followingUserIDs
        self.observesPostService = posts == nil
        self.isLoading = isLoading
        self.hasLoaded = hasLoaded

        if let posts {
            self.posts = filteredExplorePosts(posts)
        } else {
            self.posts = filteredExplorePosts(postService.fetchFeedPosts())
            postService.postsPublisher
                .receive(on: DispatchQueue.main)
                .sink { [weak self] posts in
                    guard let self else { return }
                    let filteredPosts = self.filteredExplorePosts(posts)
                    self.posts = self.mergingSavedState(into: filteredPosts)
                }
                .store(in: &cancellables)
        }
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func loadPosts() {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                let fetchedPosts = try await postService.fetchExplorePosts(
                    followingUserIDs: followingUserIDs,
                    currentUserID: currentUserID,
                    limit: fetchLimit
                )
                let posts = await postsWithUserState(fetchedPosts)

                await MainActor.run {
                    self.posts = self.filteredExplorePosts(posts)
                    self.hasLoaded = true
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.posts = self.filteredExplorePosts(self.postService.fetchFeedPosts())
                    self.errorMessage = AppStrings(language: self.language).loadRecipesError
                    self.hasLoaded = true
                    self.isLoading = false
                }
            }
        }
    }

    func refreshSavedState() {
        Task {
            let posts = await postsWithSavedState(self.posts)
            await MainActor.run {
                self.posts = posts
            }
        }
    }

    func loadPostsIfNeeded() {
        guard !hasLoaded else { return }
        loadPosts()
    }

    func refreshNotificationsIfNeeded(appState: AppState) {
        Task {
            await appState.refreshUnreadNotificationCount()
        }
    }

    func updateCurrentUser(_ user: User?) {
        currentUser = user
        currentUserID = user?.id
        refreshSavedState()
    }

    func updateFollowingUserIDs(_ userIDs: [User.ID]) {
        followingUserIDs = userIDs
    }

    func toggleLike(for post: RecipePost) {
        guard !pendingLikePostIDs.contains(post.id) else { return }

        guard let currentUser else {
            toggleLocalLike(for: post)
            return
        }

        pendingLikePostIDs.insert(post.id)
        let previousPost = posts.first(where: { $0.id == post.id })
        toggleLocalLike(for: post)

        Task {
            do {
                let updatedPost = try await postService.toggleLike(postID: post.id, user: currentUser)

                await MainActor.run {
                    if let updatedPost,
                       let index = self.posts.firstIndex(where: { $0.id == updatedPost.id }) {
                        var mergedPost = updatedPost
                        mergedPost.isSavedByCurrentUser = self.posts[index].isSavedByCurrentUser
                        self.posts[index] = mergedPost
                    }

                    self.pendingLikePostIDs.remove(post.id)
                }
            } catch {
                await MainActor.run {
                    if let previousPost,
                       let index = self.posts.firstIndex(where: { $0.id == previousPost.id }) {
                        self.posts[index] = previousPost
                    }

                    self.errorMessage = AppStrings(language: self.language).likeUpdateError
                    self.pendingLikePostIDs.remove(post.id)
                }
            }
        }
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

    func fetchPost(withID postID: RecipePost.ID) async -> RecipePost? {
        if let cachedPost = posts.first(where: { $0.id == postID }) {
            return cachedPost
        }

        return try? await postService.fetchPost(postID: postID)
    }

    func toggleSaved(for post: RecipePost) {
        guard !pendingSavePostIDs.contains(post.id) else { return }
        guard let currentUserID else {
            errorMessage = AppStrings(language: language).saveRequiresSignIn
            return
        }
        guard !post.isOwned(by: currentUserID) else {
            return
        }

        statusMessage = nil
        pendingSavePostIDs.insert(post.id)
        let previousPost = posts.first(where: { $0.id == post.id })
        let wasSaved = post.isSavedByCurrentUser

        updateLocalSavedState(for: post.id, isSaved: !wasSaved)

        Task {
            do {
                if wasSaved {
                    try await cookbookService.removeSavedRecipe(userID: currentUserID, postID: post.id)
                } else {
                    try await cookbookService.saveRecipe(userID: currentUserID, postID: post.id)
                }

                _ = await MainActor.run {
                    self.pendingSavePostIDs.remove(post.id)
                }
            } catch {
                await MainActor.run {
                    if let previousPost {
                        self.updateLocalSavedState(for: previousPost.id, isSaved: previousPost.isSavedByCurrentUser)
                    }

                    self.errorMessage = AppStrings(language: self.language).saveRecipeError
                    self.pendingSavePostIDs.remove(post.id)
                }
            }
        }
    }

    private func toggleLocalLike(for post: RecipePost) {
        if currentUserID == nil, observesPostService, postService.toggleLike(for: post.id) != nil {
            return
        }

        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }

        posts[index].isLikedByCurrentUser.toggle()
        posts[index].likeCount = posts[index].isLikedByCurrentUser
            ? posts[index].likeCount + 1
            : max(0, posts[index].likeCount - 1)
    }

    private func postsWithUserState(_ loadedPosts: [RecipePost]) async -> [RecipePost] {
        let likedPosts = await postsWithLikedState(loadedPosts)
        return await postsWithSavedState(likedPosts)
    }

    private func postsWithLikedState(_ loadedPosts: [RecipePost]) async -> [RecipePost] {
        guard let currentUserID else { return loadedPosts }

        var updatedPosts = loadedPosts

        for index in updatedPosts.indices {
            if let isLiked = try? await postService.isPostLikedByUser(
                postID: updatedPosts[index].id,
                userID: currentUserID
            ) {
                updatedPosts[index].isLikedByCurrentUser = isLiked
            }
        }

        return updatedPosts
    }

    private func postsWithSavedState(_ loadedPosts: [RecipePost]) async -> [RecipePost] {
        guard let currentUserID else { return loadedPosts }

        var updatedPosts = loadedPosts

        for index in updatedPosts.indices {
            if let isSaved = try? await cookbookService.isRecipeSaved(
                userID: currentUserID,
                postID: updatedPosts[index].id
            ) {
                updatedPosts[index].isSavedByCurrentUser = isSaved
            }
        }

        return updatedPosts
    }

    private func updateLocalSavedState(for postID: RecipePost.ID, isSaved: Bool) {
        guard let index = posts.firstIndex(where: { $0.id == postID }) else { return }
        posts[index].isSavedByCurrentUser = isSaved
    }

    private func mergingSavedState(into incomingPosts: [RecipePost]) -> [RecipePost] {
        let savedStateByPostID = Dictionary(uniqueKeysWithValues: posts.map { ($0.id, $0.isSavedByCurrentUser) })

        return incomingPosts.map { post in
            var post = post
            post.isSavedByCurrentUser = savedStateByPostID[post.id] ?? post.isSavedByCurrentUser
            return post
        }
    }

    private func filteredExplorePosts(_ incomingPosts: [RecipePost]) -> [RecipePost] {
        guard let currentUserID else { return incomingPosts }
        return incomingPosts.filter { !$0.isOwned(by: currentUserID) }
    }
}

extension ExploreViewModel {
    static var previewLoaded: ExploreViewModel {
        ExploreViewModel(posts: FeedService.shared.feedPosts(), hasLoaded: true)
    }

    static var previewEmpty: ExploreViewModel {
        ExploreViewModel(posts: [], hasLoaded: true)
    }

    static var previewLoading: ExploreViewModel {
        ExploreViewModel(posts: [], isLoading: true)
    }
}
