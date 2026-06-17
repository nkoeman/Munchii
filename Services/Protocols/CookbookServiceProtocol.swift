import Foundation

protocol CookbookServiceProtocol: AnyObject {
    func fetchMyRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost]
    func fetchSavedRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost]
    func fetchCookedRecipes(userID: User.ID, limit: Int) async throws -> [RecipePost]
    func saveRecipe(userID: User.ID, postID: RecipePost.ID) async throws
    func removeSavedRecipe(userID: User.ID, postID: RecipePost.ID) async throws
    func isRecipeSaved(userID: User.ID, postID: RecipePost.ID) async throws -> Bool
    func markRecipeCooked(userID: User.ID, recipeID: RecipePost.ID, cookedPostID: RecipePost.ID?) async throws
    func fetchMenus(userID: User.ID) async throws -> [CookbookMenu]
    func createMenu(userID: User.ID, name: String) async throws -> CookbookMenu
    func renameMenu(userID: User.ID, menuID: CookbookMenu.ID, newName: String) async throws
    func deleteMenu(userID: User.ID, menuID: CookbookMenu.ID) async throws
    func addRecipeToMenu(userID: User.ID, menuID: CookbookMenu.ID, postID: RecipePost.ID) async throws -> Bool
    func removeRecipeFromMenu(userID: User.ID, menuID: CookbookMenu.ID, postID: RecipePost.ID) async throws
    func fetchRecipesInMenu(userID: User.ID, menuID: CookbookMenu.ID) async throws -> [RecipePost]
}
