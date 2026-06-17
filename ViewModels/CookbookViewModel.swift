import Foundation

@MainActor
final class CookbookViewModel: ObservableObject {
    @Published private(set) var menus: [CookbookMenu] = []
    @Published private(set) var myRecipes: [RecipePost] = []
    @Published private(set) var savedRecipes: [RecipePost] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var statusMessage: String?

    private let cookbookService: CookbookServiceProtocol
    private let postService: PostServiceProtocol
    private let fetchLimit = 30
    private let menuNameLimit = 40
    private var language: AppLanguage = .english

    init(
        cookbookService: CookbookServiceProtocol = MockCookbookService(),
        postService: PostServiceProtocol = FeedService.shared,
        menus: [CookbookMenu]? = nil,
        myRecipes: [RecipePost]? = nil,
        savedRecipes: [RecipePost]? = nil,
        isLoading: Bool = false
    ) {
        self.cookbookService = cookbookService
        self.postService = postService
        self.isLoading = isLoading
        self.menus = menus ?? []
        self.myRecipes = myRecipes ?? []
        self.savedRecipes = savedRecipes ?? []
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func loadCookbook(for userID: User.ID?) async {
        guard let userID else {
            menus = []
            myRecipes = []
            savedRecipes = []
            errorMessage = nil
            isLoading = false
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            async let fetchedMenus = cookbookService.fetchMenus(userID: userID)
            async let fetchedMyRecipes = cookbookService.fetchMyRecipes(userID: userID, limit: fetchLimit)
            async let fetchedSavedRecipes = cookbookService.fetchSavedRecipes(userID: userID, limit: fetchLimit)

            menus = try await fetchedMenus
            myRecipes = try await fetchedMyRecipes
            savedRecipes = try await fetchedSavedRecipes
        } catch {
            menus = []
            myRecipes = postService.fetchPosts(forUserID: userID)
            savedRecipes = []
            errorMessage = AppStrings(language: language).cookbookLoadError
        }

        isLoading = false
    }

    func makePostDetailViewModel(for post: RecipePost, currentUser: User?) -> PostDetailViewModel {
        PostDetailViewModel(
            post: post,
            currentUser: currentUser,
            postService: postService,
            cookbookService: cookbookService
        )
    }

    func makeMenuDetailViewModel(for menu: CookbookMenu) -> MenuDetailViewModel {
        MenuDetailViewModel(
            menu: menu,
            cookbookService: cookbookService,
            postService: postService
        )
    }

    func clearTransientMessages() {
        errorMessage = nil
        statusMessage = nil
    }

    @discardableResult
    func createMenu(named name: String, userID: User.ID?) async -> Bool {
        guard let userID else { return false }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard validateMenuName(trimmedName) else { return false }

        do {
            let menu = try await cookbookService.createMenu(userID: userID, name: trimmedName)
            menus.insert(menu, at: 0)
            statusMessage = AppStrings(language: language).menuCreated
            errorMessage = nil
            return true
        } catch {
            errorMessage = AppStrings(language: language).menuUpdateError
            return false
        }
    }

    @discardableResult
    func addRecipe(_ post: RecipePost, toMenu menu: CookbookMenu, userID: User.ID?) async -> Bool {
        guard let userID else { return false }

        do {
            let didAdd = try await cookbookService.addRecipeToMenu(
                userID: userID,
                menuID: menu.id,
                postID: post.id
            )

            if didAdd {
                if let index = menus.firstIndex(where: { $0.id == menu.id }) {
                    menus[index] = menus[index].updatingRecipeCount(by: 1)
                }
                statusMessage = AppStrings(language: language).addedToMenu(menu.name)
            } else {
                statusMessage = AppStrings(language: language).alreadyInMenu
            }

            errorMessage = nil
            return true
        } catch {
            errorMessage = AppStrings(language: language).menuUpdateError
            return false
        }
    }

    func validateMenuName(_ name: String, excluding menuID: CookbookMenu.ID? = nil) -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            errorMessage = AppStrings(language: language).menuNameRequired
            return false
        }

        guard trimmedName.count <= menuNameLimit else {
            errorMessage = AppStrings(language: language).menuNameTooLong(menuNameLimit)
            return false
        }

        let normalizedName = trimmedName.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let hasDuplicate = menus.contains {
            $0.id != menuID &&
            $0.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current) == normalizedName
        }

        guard !hasDuplicate else {
            errorMessage = AppStrings(language: language).menuNameDuplicate
            return false
        }

        return true
    }
}

extension CookbookViewModel {
    static var previewLoaded: CookbookViewModel {
        let currentUser = MockDataService.shared.currentUser()
        let myRecipes = FeedService.shared.fetchPosts(forUserID: currentUser.id)
        let savedRecipes = FeedService.shared.fetchFeedPosts().filter { $0.author.id != currentUser.id }
        let menus = [
            CookbookMenu(name: "Weeknight Favorites", recipeCount: 2),
            CookbookMenu(name: "Dinner with Friends", recipeCount: 1)
        ]

        return CookbookViewModel(
            cookbookService: MockCookbookService(),
            postService: FeedService.shared,
            menus: menus,
            myRecipes: Array(myRecipes.prefix(2)),
            savedRecipes: Array(savedRecipes.prefix(2))
        )
    }

    static var previewEmpty: CookbookViewModel {
        CookbookViewModel(
            cookbookService: MockCookbookService(savedRecipesByUserID: [:]),
            postService: FeedService.shared,
            menus: [],
            myRecipes: [],
            savedRecipes: []
        )
    }

    static var previewLoading: CookbookViewModel {
        CookbookViewModel(
            cookbookService: MockCookbookService(),
            postService: FeedService.shared,
            menus: [],
            myRecipes: [],
            savedRecipes: [],
            isLoading: true
        )
    }
}
