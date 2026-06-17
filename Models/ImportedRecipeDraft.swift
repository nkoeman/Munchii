import Foundation

struct ImportedRecipeDraft: Codable, Equatable {
    var title: String
    var servings: Int?
    var ingredients: [ImportedIngredientDraft]
    var steps: [ImportedStepDraft]
    var warnings: [String]

    init(
        title: String = "",
        servings: Int? = nil,
        ingredients: [ImportedIngredientDraft] = [],
        steps: [ImportedStepDraft] = [],
        warnings: [String] = []
    ) {
        self.title = title
        self.servings = servings
        self.ingredients = ingredients
        self.steps = steps
        self.warnings = warnings
    }

    static let empty = ImportedRecipeDraft(
        ingredients: [ImportedIngredientDraft()],
        steps: [ImportedStepDraft(order: 1)]
    )
}
