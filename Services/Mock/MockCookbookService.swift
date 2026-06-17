import Foundation

final class MockCookbookService: CookbookServiceProtocol {
    private let postService: PostServiceProtocol
    private let fallbackSavedRecipesByUserID: [User.ID: [RecipePost]]
    private var savedRecipeIDsByUserID: [User.ID: [RecipePost.ID]] = [:]
    private var cookedRecipeIDsByUserID: [User.ID: [RecipePost.ID]] = [:]
    private var menusByUserID: [User.ID: [CookbookMenu]] = [:]
    private var menuRecipeIDsByKey: [String: [RecipePost.ID]] = [:]

    init(
        postService: PostServiceProtocol = FeedService.shared,
        savedRecipesByUserID: [User.ID: [RecipePost]] = [:],
        menusByUserID: [User.ID: [CookbookMenu]] = [:],
        menuRecipesByKey: [String: [RecipePost.ID]] = [:]
    ) {
        self.postService = postService
        self.fallbackSavedRecipesByUserID = savedRecipesByUserID
        self.savedRecipeIDsByUserID = savedRecipesByUserID.mapValues { $0.map(\.id) }
        self.menusByUserID = menusByUserID
        self.menuRecipeIDsByKey = menuRecipesByKey
    }

    func fetchMyRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost] {
        Array(postService.fetchPosts(forUserID: userID).prefix(limit))
    }

    func fetchSavedRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost] {
        if let savedRecipeIDs = savedRecipeIDsByUserID[userID], !savedRecipeIDs.isEmpty {
            let postsByID = Dictionary(uniqueKeysWithValues: postService.fetchFeedPosts().map { ($0.id, $0) })
            return Array(savedRecipeIDs.compactMap { postID in
                guard var post = postsByID[postID] else { return nil }
                post.isSavedByCurrentUser = true
                return post
            }.prefix(limit))
        }

        if let savedRecipes = fallbackSavedRecipesByUserID[userID] {
            return Array(savedRecipes.prefix(limit)).map { post in
                var post = post
                post.isSavedByCurrentUser = true
                return post
            }
        }

        return []
    }

    func fetchCookedRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost] {
        let cookedRecipeIDs = cookedRecipeIDsByUserID[userID, default: []]
        let postsByID = Dictionary(uniqueKeysWithValues: postService.fetchFeedPosts().map { ($0.id, $0) })
        return Array(cookedRecipeIDs.compactMap { postsByID[$0] }.prefix(limit))
    }

    func saveRecipe(userID: User.ID, postID: RecipePost.ID) async throws {
        if let post = postService.fetchFeedPosts().first(where: { $0.id == postID }),
           post.isOwned(by: userID) {
            return
        }

        var savedRecipeIDs = savedRecipeIDsByUserID[userID, default: []]
        savedRecipeIDs.removeAll { $0 == postID }
        savedRecipeIDs.insert(postID, at: 0)
        savedRecipeIDsByUserID[userID] = savedRecipeIDs
    }

    func removeSavedRecipe(userID: User.ID, postID: RecipePost.ID) async throws {
        savedRecipeIDsByUserID[userID]?.removeAll { $0 == postID }
    }

    func isRecipeSaved(userID: User.ID, postID: RecipePost.ID) async throws -> Bool {
        savedRecipeIDsByUserID[userID]?.contains(postID) == true
    }

    func markRecipeCooked(userID: User.ID, recipeID: RecipePost.ID, cookedPostID: RecipePost.ID?) async throws {
        let storedPostID = cookedPostID ?? recipeID
        var cookedRecipeIDs = cookedRecipeIDsByUserID[userID, default: []]
        cookedRecipeIDs.removeAll { $0 == storedPostID || $0 == recipeID }
        cookedRecipeIDs.insert(storedPostID, at: 0)
        cookedRecipeIDsByUserID[userID] = cookedRecipeIDs
    }

    func fetchMenus(userID: User.ID) async throws -> [CookbookMenu] {
        menusByUserID[userID, default: []].sorted { $0.updatedAt > $1.updatedAt }
    }

    func createMenu(userID: User.ID, name: String) async throws -> CookbookMenu {
        let menu = CookbookMenu(name: name)
        var menus = menusByUserID[userID, default: []]
        menus.insert(menu, at: 0)
        menusByUserID[userID] = menus
        return menu
    }

    func renameMenu(userID: User.ID, menuID: CookbookMenu.ID, newName: String) async throws {
        guard let index = menusByUserID[userID]?.firstIndex(where: { $0.id == menuID }) else { return }
        guard let menu = menusByUserID[userID]?[index] else { return }
        menusByUserID[userID]?[index] = menu.renamed(to: newName)
    }

    func deleteMenu(userID: User.ID, menuID: CookbookMenu.ID) async throws {
        menusByUserID[userID]?.removeAll { $0.id == menuID }
        menuRecipeIDsByKey.removeValue(forKey: menuKey(userID: userID, menuID: menuID))
    }

    func addRecipeToMenu(userID: User.ID, menuID: CookbookMenu.ID, postID: RecipePost.ID) async throws -> Bool {
        let key = menuKey(userID: userID, menuID: menuID)
        var recipeIDs = menuRecipeIDsByKey[key, default: []]

        guard !recipeIDs.contains(postID) else { return false }

        recipeIDs.insert(postID, at: 0)
        menuRecipeIDsByKey[key] = recipeIDs
        updateMenuCount(for: userID, menuID: menuID, delta: 1)
        return true
    }

    func removeRecipeFromMenu(userID: User.ID, menuID: CookbookMenu.ID, postID: RecipePost.ID) async throws {
        let key = menuKey(userID: userID, menuID: menuID)
        let previousCount = menuRecipeIDsByKey[key]?.count ?? 0
        menuRecipeIDsByKey[key]?.removeAll { $0 == postID }
        let updatedCount = menuRecipeIDsByKey[key]?.count ?? 0

        if updatedCount < previousCount {
            updateMenuCount(for: userID, menuID: menuID, delta: -1)
        }
    }

    func fetchRecipesInMenu(userID: User.ID, menuID: CookbookMenu.ID) async throws -> [RecipePost] {
        let key = menuKey(userID: userID, menuID: menuID)
        let recipeIDs = menuRecipeIDsByKey[key, default: []]
        let postsByID = Dictionary(uniqueKeysWithValues: postService.fetchFeedPosts().map { ($0.id, $0) })

        return recipeIDs.compactMap { postsByID[$0] }
    }

    private func menuKey(userID: User.ID, menuID: CookbookMenu.ID) -> String {
        "\(userID)::\(menuID)"
    }

    private func updateMenuCount(for userID: User.ID, menuID: CookbookMenu.ID, delta: Int) {
        guard let index = menusByUserID[userID]?.firstIndex(where: { $0.id == menuID }) else { return }
        guard let menu = menusByUserID[userID]?[index] else { return }
        menusByUserID[userID]?[index] = menu.updatingRecipeCount(by: delta)
    }
}
