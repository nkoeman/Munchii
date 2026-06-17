import Foundation

protocol RecipeImportServiceProtocol: AnyObject {
    func parseRecipeText(rawText: String, language: AppLanguage) async throws -> ImportedRecipeDraft
}
