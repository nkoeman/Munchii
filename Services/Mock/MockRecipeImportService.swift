import Foundation

final class MockRecipeImportService: RecipeImportServiceProtocol {
    func parseRecipeText(rawText: String, language: AppLanguage) async throws -> ImportedRecipeDraft {
        ImportedRecipeDraft(
            title: language == .dutch ? "Romige tomatenpasta" : "Creamy Tomato Pasta",
            servings: 4,
            ingredients: [
                ImportedIngredientDraft(name: language == .dutch ? "Pasta" : "Pasta", quantity: "300", unit: "g", originalText: "300g pasta"),
                ImportedIngredientDraft(name: language == .dutch ? "Tomaten" : "Tomatoes", quantity: "4", unit: nil, originalText: "4 tomatoes"),
                ImportedIngredientDraft(name: language == .dutch ? "Olijfolie" : "Olive oil", quantity: "2", unit: "tbsp", originalText: "2 tbsp olive oil")
            ],
            steps: [
                ImportedStepDraft(order: 1, instruction: language == .dutch ? "Kook de pasta in gezouten water." : "Boil the pasta in salted water.", durationMinutes: 10, originalText: "Boil the pasta 10 minutes."),
                ImportedStepDraft(order: 2, instruction: language == .dutch ? "Roer de tomaten en olijfolie erdoor." : "Stir through the tomatoes and olive oil.", durationMinutes: nil, originalText: "Mix with tomatoes and oil.")
            ],
            warnings: [
                language == .dutch
                    ? "Sommige hoeveelheden konden niet met zekerheid worden afgeleid."
                    : "Some quantities could not be determined with confidence."
            ]
        )
    }
}
