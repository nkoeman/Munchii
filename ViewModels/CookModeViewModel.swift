import Foundation

@MainActor
final class CookModeViewModel: ObservableObject {
    @Published private(set) var post: RecipePost
    @Published private(set) var selectedServings: Int
    @Published private(set) var currentStepIndex = 0
    @Published private(set) var isMarkingCooked = false
    @Published private(set) var errorMessage: String?

    private let cookbookService: CookbookServiceProtocol
    private var language: AppLanguage = .english

    init(
        post: RecipePost,
        cookbookService: CookbookServiceProtocol = MockCookbookService()
    ) {
        self.post = post
        self.cookbookService = cookbookService
        self.selectedServings = max(1, min(50, post.servings ?? 1))
    }

    var scaledIngredients: [ScaledRecipeIngredient] {
        post.scaledIngredients(servings: selectedServings)
    }

    var steps: [RecipeStep] {
        post.recipeSteps
    }

    var currentStep: RecipeStep? {
        guard steps.indices.contains(currentStepIndex) else { return nil }
        return steps[currentStepIndex]
    }

    var canGoBack: Bool {
        currentStepIndex > 0
    }

    var canGoForward: Bool {
        currentStepIndex < steps.count - 1
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func decrementServings() {
        selectedServings = max(1, selectedServings - 1)
    }

    func incrementServings() {
        selectedServings = min(50, selectedServings + 1)
    }

    func previousStep() {
        currentStepIndex = max(0, currentStepIndex - 1)
    }

    func nextStep() {
        guard !steps.isEmpty else { return }
        currentStepIndex = min(steps.count - 1, currentStepIndex + 1)
    }

    func markCooked(userID: User.ID?) async -> Bool {
        guard let userID else { return false }
        guard !isMarkingCooked else { return false }

        isMarkingCooked = true
        errorMessage = nil

        do {
            try await cookbookService.markRecipeCooked(userID: userID, recipeID: post.id, cookedPostID: nil)
            isMarkingCooked = false
            return true
        } catch {
            errorMessage = AppStrings(language: language).cookedTrackingError
            isMarkingCooked = false
            return false
        }
    }
}

