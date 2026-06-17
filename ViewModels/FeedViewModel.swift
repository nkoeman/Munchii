import Combine
import Foundation

final class FeedViewModel: ObservableObject {
    @Published private(set) var posts: [RecipePost] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published private(set) var errorMessage: String?

    private let postService: PostServiceProtocol
    private let observesPostService: Bool
    private let fetchLimit = 30
    private var currentUser: User?
    private var currentUserID: User.ID?
    private var followingUserIDs: [User.ID]
    private var pendingLikePostIDs = Set<RecipePost.ID>()
    private var cancellables = Set<AnyCancellable>()

    init(
        postService: PostServiceProtocol = FeedService.shared,
        currentUser: User? = nil,
        currentUserID: User.ID? = nil,
        followingUserIDs: [User.ID] = [],
        posts: [RecipePost]? = nil,
        isLoading: Bool = false,
        hasLoaded: Bool = false
    ) {
        self.postService = postService
        self.currentUser = currentUser
        self.currentUserID = currentUser?.id ?? currentUserID
        self.followingUserIDs = followingUserIDs
        observesPostService = posts == nil
        self.isLoading = isLoading
        self.hasLoaded = hasLoaded

        if let posts {
            self.posts = posts
        } else {
            self.posts = postService.fetchFeedPosts()
            postService.postsPublisher
                .receive(on: DispatchQueue.main)
                .sink { [weak self] posts in
                    self?.posts = posts
                }
                .store(in: &cancellables)
        }
    }

    func loadPosts() {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                let fetchedPosts: [RecipePost]

                if let currentUserID {
                    let feedUserIDs = Array(Set(followingUserIDs + [currentUserID]))
                    fetchedPosts = try await postService.fetchFeedPosts(forUserIDs: feedUserIDs, limit: fetchLimit)
                } else {
                    fetchedPosts = try await postService.fetchFeedPosts(limit: fetchLimit)
                }

                let posts = await postsWithLikedState(fetchedPosts)

                await MainActor.run {
                    self.posts = posts
                    self.hasLoaded = true
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.posts = self.postService.fetchFeedPosts()
                    self.errorMessage = "Couldn't load recipes right now."
                    self.hasLoaded = true
                    self.isLoading = false
                }
            }
        }
    }

    func loadPostsIfNeeded() {
        guard !hasLoaded else { return }
        loadPosts()
    }

    func updateCurrentUserID(_ userID: User.ID?) {
        currentUserID = userID
    }

    func updateCurrentUser(_ user: User?) {
        currentUser = user
        currentUserID = user?.id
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

                    self.errorMessage = "Couldn't update that like right now."
                    self.pendingLikePostIDs.remove(post.id)
                }
            }
        }
    }

    @MainActor
    func makePostDetailViewModel(for post: RecipePost, currentUser: User?) -> PostDetailViewModel {
        PostDetailViewModel(post: post, currentUser: currentUser, postService: postService)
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

extension FeedViewModel {
    static var previewLoaded: FeedViewModel {
        FeedViewModel(posts: FeedService.shared.feedPosts(), hasLoaded: true)
    }

    static var previewEmpty: FeedViewModel {
        FeedViewModel(posts: [], hasLoaded: true)
    }

    static var previewLoading: FeedViewModel {
        FeedViewModel(posts: [], isLoading: true)
    }
}
