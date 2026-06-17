import Combine
import Foundation

final class ProfileViewModel: ObservableObject {
    @Published private(set) var user: User
    @Published private(set) var posts: [RecipePost] = []
    @Published private(set) var cookedRecipes: [RecipePost] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isFollowing = false
    @Published private(set) var isLoadingRelationship = false
    @Published private(set) var isDeletingPost = false
    @Published private(set) var errorMessage: String?

    private let postService: PostServiceProtocol
    private let cookbookService: CookbookServiceProtocol
    private let storageService: StorageServiceProtocol
    private let userService: UserServiceProtocol
    private let observesPostService: Bool
    private let fetchLimit = 30
    private var language: AppLanguage = .english
    private var currentUser: User?
    private var currentUserID: User.ID?
    private var pendingLikePostIDs = Set<RecipePost.ID>()
    private var cancellables = Set<AnyCancellable>()

    init(
        user: User = MockDataService.shared.currentUser(),
        postService: PostServiceProtocol = FeedService.shared,
        cookbookService: CookbookServiceProtocol = MockCookbookService(),
        storageService: StorageServiceProtocol = MockStorageService(),
        userService: UserServiceProtocol = MockUserService(),
        currentUser: User? = nil,
        currentUserID: User.ID? = nil,
        posts: [RecipePost]? = nil
    ) {
        self.user = user
        self.postService = postService
        self.cookbookService = cookbookService
        self.storageService = storageService
        self.userService = userService
        self.currentUser = currentUser
        self.currentUserID = currentUser?.id ?? currentUserID ?? user.id
        observesPostService = posts == nil

        if let posts {
            self.posts = posts.sorted { $0.createdAt > $1.createdAt }
        } else {
            refreshCachedPosts()

            postService.postsPublisher
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    self?.refreshCachedPosts()
                }
                .store(in: &cancellables)
        }
    }

    func updateUser(_ user: User) {
        guard self.user != user else { return }
        self.user = user
        refreshCachedPosts()
    }

    func updateCurrentUserID(_ userID: User.ID?) {
        currentUserID = userID
    }

    func updateCurrentUser(_ user: User?) {
        currentUser = user
        currentUserID = user?.id
    }

    func setErrorMessage(_ message: String?) {
        errorMessage = message
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    @MainActor
    func loadPosts() async {
        guard observesPostService else { return }

        isLoading = true
        errorMessage = nil

        do {
            let fetchedPosts = try await postService.fetchPosts(forUserID: user.id, limit: fetchLimit)
            posts = await postsWithLikedState(fetchedPosts)
        } catch {
            posts = postService.fetchPosts(forUserID: user.id)
            errorMessage = AppStrings(language: language).profileLoadError
        }

        isLoading = false
    }

    @MainActor
    func loadCookedRecipes(for userID: User.ID?) async {
        guard let userID else {
            cookedRecipes = []
            return
        }

        do {
            cookedRecipes = try await cookbookService.fetchCookedRecipes(userID: userID, limit: fetchLimit)
        } catch {
            cookedRecipes = []
        }
    }

    @MainActor
    func loadRelationship(currentUserID: User.ID?) async {
        self.currentUserID = currentUserID
        guard let currentUserID, currentUserID != user.id else {
            isFollowing = false
            return
        }

        isLoadingRelationship = true
        errorMessage = nil

        do {
            async let relationship = userService.isFollowing(currentUserID: currentUserID, targetUserID: user.id)
            async let freshUser = userService.fetchUser(id: user.id)

            isFollowing = try await relationship

            if let freshUser = try await freshUser {
                user = freshUser
            }
        } catch {
            errorMessage = AppStrings(language: language).profileRemoteLoadError
        }

        isLoadingRelationship = false
    }

    @MainActor
    func applyFollowState(_ following: Bool) {
        guard isFollowing != following else { return }
        isFollowing = following
        user = user.updatedFollowerCounts(followerDelta: following ? 1 : -1)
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
                    if let updatedPost, let index = self.posts.firstIndex(where: { $0.id == updatedPost.id }) {
                        self.posts[index] = updatedPost
                    }

                    self.pendingLikePostIDs.remove(post.id)
                }
            } catch {
                await MainActor.run {
                    if let previousPost, let index = self.posts.firstIndex(where: { $0.id == previousPost.id }) {
                        self.posts[index] = previousPost
                    }

                    self.errorMessage = AppStrings(language: self.language).likeUpdateError
                    self.pendingLikePostIDs.remove(post.id)
                }
            }
        }
    }

    @MainActor
    func deletePost(_ post: RecipePost) async {
        guard !isDeletingPost else { return }

        let actingUserID = currentUser?.id ?? currentUserID
        guard let actingUserID, actingUserID == post.author.id else {
            errorMessage = AppStrings(language: language).profileDeletePermissionError
            return
        }

        isDeletingPost = true
        errorMessage = nil

        do {
            try await postService.deletePost(post, actingUserID: actingUserID)

            if !post.imageURLs.isEmpty {
                try? await storageService.deleteImages(at: post.imageURLs)
            }

            posts.removeAll { $0.id == post.id }
        } catch {
            errorMessage = AppStrings(language: language).profileDeleteError
        }

        isDeletingPost = false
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

    private func toggleLocalLike(for post: RecipePost) {
        if currentUserID == nil, observesPostService, postService.toggleLike(for: post.id) != nil {
            return
        }

        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }

        posts[index].isLikedByCurrentUser.toggle()

        if posts[index].isLikedByCurrentUser {
            posts[index].likeCount += 1
        } else {
            posts[index].likeCount = max(0, posts[index].likeCount - 1)
        }
    }

    private func refreshCachedPosts() {
        guard observesPostService else { return }
        posts = postService.fetchPosts(forUserID: user.id)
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
}

extension ProfileViewModel {
    static var previewWithPosts: ProfileViewModel {
        let user = MockDataService.shared.currentUser()
        return ProfileViewModel(user: user, posts: FeedService.shared.posts(for: user.id))
    }

    static var previewEmpty: ProfileViewModel {
        ProfileViewModel(user: MockDataService.shared.currentUser(), posts: [])
    }
}
