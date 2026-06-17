import Combine
import Foundation

@MainActor
final class PostDetailViewModel: ObservableObject {
    @Published private(set) var post: RecipePost
    @Published private(set) var selectedServings: Int
    @Published private(set) var comments: [Comment] = []
    @Published private(set) var isLoadingComments = false
    @Published private(set) var isSubmittingComment = false
    @Published private(set) var isUpdatingSavedState = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var statusMessage: String?
    @Published var draftComment = ""

    let commentLimit = 300

    private let postService: PostServiceProtocol
    private let cookbookService: CookbookServiceProtocol
    private let currentUser: User?
    private let fetchLimit = 50
    private var language: AppLanguage = .english
    private var pendingLike = false
    private var cancellables = Set<AnyCancellable>()

    init(
        post: RecipePost,
        currentUser: User?,
        postService: PostServiceProtocol = FeedService.shared,
        cookbookService: CookbookServiceProtocol = MockCookbookService(),
        comments: [Comment] = []
    ) {
        self.post = post
        self.selectedServings = max(1, min(50, post.servings ?? 1))
        self.currentUser = currentUser
        self.postService = postService
        self.cookbookService = cookbookService
        self.comments = comments

        postService.postsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] posts in
                guard
                    let self,
                    let updatedPost = posts.first(where: { $0.id == self.post.id })
                else {
                    return
                }

                var mergedPost = updatedPost
                mergedPost.isSavedByCurrentUser = self.post.isSavedByCurrentUser
                self.post = mergedPost
            }
            .store(in: &cancellables)
    }

    var trimmedDraftComment: String {
        draftComment.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmitComment: Bool {
        !trimmedDraftComment.isEmpty
            && trimmedDraftComment.count <= commentLimit
            && !isSubmittingComment
            && currentUser != nil
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    var canScaleRecipe: Bool {
        (post.servings ?? 0) > 0 && !post.recipeIngredients.isEmpty
    }

    var scaledIngredientLines: [ScaledRecipeIngredient] {
        post.scaledIngredients(servings: selectedServings)
    }

    func decrementServings() {
        selectedServings = max(1, selectedServings - 1)
    }

    func incrementServings() {
        selectedServings = min(50, selectedServings + 1)
    }

    func loadComments() async {
        guard !isLoadingComments else { return }

        isLoadingComments = true
        errorMessage = nil

        do {
            comments = try await postService.fetchComments(postID: post.id, limit: fetchLimit)
        } catch {
            errorMessage = AppStrings(language: language).commentsLoadError
        }

        isLoadingComments = false
    }

    func loadSavedState() async {
        guard let currentUser else { return }

        if let isSaved = try? await cookbookService.isRecipeSaved(userID: currentUser.id, postID: post.id) {
            post.isSavedByCurrentUser = isSaved
        }
    }

    func fetchOriginalRecipe() async -> RecipePost? {
        guard let originalRecipeID = post.originalRecipeID else { return nil }
        return try? await postService.fetchPost(postID: originalRecipeID)
    }

    func submitComment() async {
        guard canSubmitComment, let currentUser else {
            if trimmedDraftComment.count > commentLimit {
                errorMessage = AppStrings(language: language).commentLimitMessage(commentLimit)
            }
            return
        }

        isSubmittingComment = true
        errorMessage = nil
        let expectedCommentCount = post.commentCount + 1

        do {
            let comment = try await postService.addComment(
                postID: post.id,
                text: trimmedDraftComment,
                author: currentUser
            )
            comments.append(comment)
            post.commentCount = max(post.commentCount, expectedCommentCount)
            draftComment = ""
        } catch {
            errorMessage = AppStrings(language: language).commentAddError
        }

        isSubmittingComment = false
    }

    func toggleLike() {
        guard !pendingLike else { return }
        guard let currentUser else {
            errorMessage = AppStrings(language: language).likeRequiresSignIn
            return
        }

        pendingLike = true
        let previousPost = post

        post.isLikedByCurrentUser.toggle()
        post.likeCount = post.isLikedByCurrentUser
            ? post.likeCount + 1
            : max(0, post.likeCount - 1)

        Task {
            do {
                if let updatedPost = try await postService.toggleLike(postID: post.id, user: currentUser) {
                    var mergedPost = updatedPost
                    mergedPost.isSavedByCurrentUser = post.isSavedByCurrentUser
                    post = mergedPost
                }
            } catch {
                post = previousPost
                errorMessage = AppStrings(language: language).likeUpdateError
            }

            pendingLike = false
        }
    }

    func toggleSaved() {
        guard !isUpdatingSavedState else { return }
        guard let currentUser else {
            errorMessage = AppStrings(language: language).saveRequiresSignIn
            return
        }
        guard !post.isOwned(by: currentUser.id) else {
            return
        }

        statusMessage = nil
        isUpdatingSavedState = true
        let wasSaved = post.isSavedByCurrentUser
        post.isSavedByCurrentUser.toggle()

        Task {
            do {
                if wasSaved {
                    try await cookbookService.removeSavedRecipe(userID: currentUser.id, postID: post.id)
                } else {
                    try await cookbookService.saveRecipe(userID: currentUser.id, postID: post.id)
                }
            } catch {
                post.isSavedByCurrentUser = wasSaved
                errorMessage = AppStrings(language: language).saveRecipeError
            }

            isUpdatingSavedState = false
        }
    }
}

extension PostDetailViewModel {
    static var previewWithComments: PostDetailViewModel {
        let post = FeedService.shared.feedPosts()[0]
        let user = MockDataService.shared.currentUser()
        return PostDetailViewModel(
            post: post,
            currentUser: user,
            comments: [
                Comment(postID: post.id, userID: user.id, userDisplayName: user.displayName, text: "The lemon cream is beautifully balanced."),
                Comment(postID: post.id, userID: "preview-guest", userDisplayName: "Mara Vos", text: "I would make this again with toasted almonds.")
            ]
        )
    }

    static var previewEmpty: PostDetailViewModel {
        PostDetailViewModel(
            post: FeedService.shared.feedPosts()[2],
            currentUser: MockDataService.shared.currentUser()
        )
    }
}
