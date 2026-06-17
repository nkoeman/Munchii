import Foundation
import UIKit

@MainActor
final class RecipePhotoImportViewModel: ObservableObject, ImportedRecipeDraftReviewing {
    enum State: Equatable {
        case idle
        case selectingImage
        case recognizingText
        case structuringRecipe
        case reviewReady
        case failed
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var selectedImage: UIImage?
    @Published private(set) var extractedText = ""
    @Published private(set) var errorMessage: String?
    @Published var importedDraft: ImportedRecipeDraft?

    private let ocrService: RecipeOCRServiceProtocol
    private let recipeImportService: RecipeImportServiceProtocol
    private var language: AppLanguage = .english

    init(
        ocrService: RecipeOCRServiceProtocol = VisionRecipeOCRService(),
        recipeImportService: RecipeImportServiceProtocol = MockRecipeImportService()
    ) {
        self.ocrService = ocrService
        self.recipeImportService = recipeImportService
    }

    convenience init(
        previewState: State,
        language: AppLanguage = .english,
        importedDraft: ImportedRecipeDraft? = nil,
        errorMessage: String? = nil
    ) {
        self.init(
            ocrService: VisionRecipeOCRService(),
            recipeImportService: MockRecipeImportService()
        )
        self.language = language
        self.state = previewState
        self.importedDraft = importedDraft
        self.errorMessage = errorMessage
    }

    var isProcessing: Bool {
        state == .recognizingText || state == .structuringRecipe
    }

    var statusMessage: String? {
        let strings = AppStrings(language: language)

        switch state {
        case .recognizingText:
            return strings.ocrReadingRecipe
        case .structuringRecipe:
            return strings.importStructuringRecipe
        default:
            return nil
        }
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func beginImageSelection() {
        state = .selectingImage
        errorMessage = nil
    }

    func processImage(_ image: UIImage) async {
        selectedImage = image
        extractedText = ""
        importedDraft = nil
        errorMessage = nil
        state = .recognizingText

        do {
            let recognizedText = try await ocrService.recognizeText(from: image, language: language)
            let trimmedText = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !trimmedText.isEmpty else {
                errorMessage = AppStrings(language: language).ocrNoReadableText
                state = .failed
                return
            }

            extractedText = trimmedText
            state = .structuringRecipe

            let importedRecipe = try await recipeImportService.parseRecipeText(
                rawText: trimmedText,
                language: language
            )

            importedDraft = importedRecipe.normalized
            state = .reviewReady
        } catch let error as RecipeImportServiceError {
            print("Recipe import service error: \(error)")
            switch error {
            case .invalidResponse:
                errorMessage = AppStrings(language: language).importRecipeFailed
            case .authenticationRequired:
                errorMessage = AppStrings(language: language).importRecipeAuthenticationRequired
            }
            state = .failed
        } catch {
            print("Recipe import unexpected error: \(error)")
            if state == .recognizingText {
                errorMessage = AppStrings(language: language).ocrCouldNotReadRecipe
            } else {
                errorMessage = AppStrings(language: language).importRecipeFailed
            }
            state = .failed
        }
    }

    func setCameraUnavailable() {
        errorMessage = AppStrings(language: language).ocrCameraUnavailable
        state = .failed
    }

    func setCameraPermissionDenied() {
        errorMessage = AppStrings(language: language).ocrCameraPermissionDenied
        state = .failed
    }

    func setSelectionCancelled() {
        if state == .selectingImage {
            state = .idle
        }
    }

    func clearError() {
        if state == .failed {
            state = .idle
        }
        errorMessage = nil
    }

    func resetForRetry() {
        selectedImage = nil
        extractedText = ""
        importedDraft = nil
        errorMessage = nil
        state = .idle
    }

    func finishReview() {
        state = .idle
        errorMessage = nil
        importedDraft = nil
    }

    func cancelReview() {
        finishReview()
    }

    func updateTitle(_ value: String) {
        guard importedDraft != nil else { return }
        importedDraft?.title = value
    }

    func updateServings(_ value: String) {
        guard importedDraft != nil else { return }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        importedDraft?.servings = Int(trimmed)
    }

    func addIngredient() {
        guard importedDraft != nil else { return }
        importedDraft?.ingredients.append(ImportedIngredientDraft())
    }

    func removeIngredient(_ ingredientID: UUID) {
        guard importedDraft != nil else { return }
        importedDraft?.ingredients.removeAll { $0.id == ingredientID }
        if importedDraft?.ingredients.isEmpty == true {
            importedDraft?.ingredients = [ImportedIngredientDraft()]
        }
    }

    func updateIngredientName(_ value: String, ingredientID: UUID) {
        mutateIngredient(ingredientID) { $0.name = value }
    }

    func updateIngredientQuantity(_ value: String, ingredientID: UUID) {
        mutateIngredient(ingredientID) { $0.quantity = value.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty }
    }

    func updateIngredientUnit(_ value: String, ingredientID: UUID) {
        mutateIngredient(ingredientID) { $0.unit = value.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty }
    }

    func addStep() {
        guard importedDraft != nil else { return }
        let nextOrder = (importedDraft?.steps.count ?? 0) + 1
        importedDraft?.steps.append(ImportedStepDraft(order: nextOrder))
    }

    func removeStep(_ stepID: UUID) {
        guard importedDraft != nil else { return }
        importedDraft?.steps.removeAll { $0.id == stepID }
        if importedDraft?.steps.isEmpty == true {
            importedDraft?.steps = [ImportedStepDraft(order: 1)]
        }
        normalizeStepOrder()
    }

    func updateStepInstruction(_ value: String, stepID: UUID) {
        mutateStep(stepID) { $0.instruction = value }
    }

    func updateStepDuration(_ value: String, stepID: UUID) {
        mutateStep(stepID) { step in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            step.durationMinutes = Int(trimmed)
        }
    }

    private func mutateIngredient(_ ingredientID: UUID, mutation: (inout ImportedIngredientDraft) -> Void) {
        guard let index = importedDraft?.ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        mutation(&importedDraft!.ingredients[index])
    }

    private func mutateStep(_ stepID: UUID, mutation: (inout ImportedStepDraft) -> Void) {
        guard let index = importedDraft?.steps.firstIndex(where: { $0.id == stepID }) else { return }
        mutation(&importedDraft!.steps[index])
    }

    private func normalizeStepOrder() {
        guard var steps = importedDraft?.steps else { return }
        steps = steps.enumerated().map { index, step in
            ImportedStepDraft(
                id: step.id,
                order: index + 1,
                instruction: step.instruction,
                durationMinutes: step.durationMinutes,
                originalText: step.originalText
            )
        }
        importedDraft?.steps = steps
    }
}

private extension ImportedRecipeDraft {
    var normalized: ImportedRecipeDraft {
        ImportedRecipeDraft(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            servings: servings,
            ingredients: ingredients.isEmpty ? [ImportedIngredientDraft()] : ingredients,
            steps: steps.isEmpty ? [ImportedStepDraft(order: 1)] : steps.sorted { $0.order < $1.order },
            warnings: warnings.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        )
    }
}

private extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
