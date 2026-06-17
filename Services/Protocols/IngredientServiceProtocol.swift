import Foundation

protocol IngredientServiceProtocol: AnyObject {
    func localSuggestions(for query: String, limit: Int) -> [Ingredient]
    func searchIngredients(matching query: String, limit: Int) async throws -> [Ingredient]
}
