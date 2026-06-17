import Foundation

@MainActor
final class MenuDetailViewModel: ObservableObject {
    @Published private(set) var menu: CookbookMenu
    @Published private(set) var recipes: [RecipePost] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isDeleting = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var statusMessage: String?
    @Published private(set) var isDeleted = false

    private let cookbookService: CookbookServiceProtocol
    private let postService: PostServiceProtocol
    private let menuNameLimit = 40
    private var language: AppLanguage = .english

    init(
        menu: CookbookMenu,
        cookbookService: CookbookServiceProtocol = MockCookbookService(),
        postService: PostServiceProtocol = FeedService.shared,
        recipes: [RecipePost] = [],
        isLoading: Bool = false
    ) {
        self.menu = menu
        self.cookbookService = cookbookService
        self.postService = postService
        self.recipes = recipes
        self.isLoading = isLoading
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func clearTransientMessages() {
        errorMessage = nil
        statusMessage = nil
    }

    func loadRecipes(for userID: User.ID?) async {
        guard let userID else {
            recipes = []
            isLoading = false
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            recipes = try await cookbookService.fetchRecipesInMenu(userID: userID, menuID: menu.id)
        } catch {
            recipes = []
            errorMessage = AppStrings(language: language).menuUpdateError
        }

        isLoading = false
    }

    func removeRecipe(_ post: RecipePost, userID: User.ID?) async {
        guard let userID else { return }

        errorMessage = nil

        do {
            try await cookbookService.removeRecipeFromMenu(userID: userID, menuID: menu.id, postID: post.id)
            recipes.removeAll { $0.id == post.id }
            menu = menu.updatingRecipeCount(by: -1)
            statusMessage = AppStrings(language: language).removedFromMenu
        } catch {
            errorMessage = AppStrings(language: language).menuUpdateError
        }
    }

    @discardableResult
    func renameMenu(to newName: String, userID: User.ID?) async -> Bool {
        guard let userID else { return false }

        let trimmedName = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = AppStrings(language: language).menuNameRequired
            return false
        }

        guard trimmedName.count <= menuNameLimit else {
            errorMessage = AppStrings(language: language).menuNameTooLong(menuNameLimit)
            return false
        }

        do {
            try await cookbookService.renameMenu(userID: userID, menuID: menu.id, newName: trimmedName)
            menu = menu.renamed(to: trimmedName)
            statusMessage = AppStrings(language: language).menuUpdated
            return true
        } catch {
            errorMessage = AppStrings(language: language).menuUpdateError
            return false
        }
    }

    func deleteMenu(userID: User.ID?) async {
        guard let userID else { return }

        isDeleting = true
        errorMessage = nil

        do {
            try await cookbookService.deleteMenu(userID: userID, menuID: menu.id)
            isDeleted = true
        } catch {
            errorMessage = AppStrings(language: language).menuUpdateError
        }

        isDeleting = false
    }

    func makePostDetailViewModel(for post: RecipePost, currentUser: User?) -> PostDetailViewModel {
        PostDetailViewModel(
            post: post,
            currentUser: currentUser,
            postService: postService,
            cookbookService: cookbookService
        )
    }
}

extension MenuDetailViewModel {
    static var previewLoaded: MenuDetailViewModel {
        let menu = CookbookMenu(name: "Weekend Dinner", recipeCount: 2)
        return MenuDetailViewModel(
            menu: menu,
            recipes: Array(FeedService.shared.feedPosts().prefix(2))
        )
    }

    static var previewEmpty: MenuDetailViewModel {
        MenuDetailViewModel(
            menu: CookbookMenu(name: "Summer Supper", recipeCount: 0),
            recipes: []
        )
    }
}
