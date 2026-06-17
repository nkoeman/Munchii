import Foundation
import SwiftUI
import UIKit

final class CreatePostViewModel: ObservableObject {
    @Published var recipeTitle = ""
    @Published var servingsText = ""
    @Published private(set) var ingredientDrafts: [RecipeIngredientDraft] = [RecipeIngredientDraft()]
    @Published private(set) var stepDrafts: [RecipeStepDraft] = [RecipeStepDraft(order: 1)]
    @Published private(set) var selectedImages: [SelectedRecipeImage] = []
    @Published private(set) var validationMessage: String?
    @Published private(set) var successMessage: String?
    @Published private(set) var importedDraftMessage: String?
    @Published private(set) var isPublishing = false
    @Published private(set) var publishStatusMessage: String?

    private let ingredientService: IngredientServiceProtocol
    private let postService: PostServiceProtocol
    private let storageService: StorageServiceProtocol
    private let maxImages = 5
    private var language: AppLanguage = .english

    init(
        ingredientService: IngredientServiceProtocol = LocalIngredientService(),
        postService: PostServiceProtocol = FeedService.shared,
        storageService: StorageServiceProtocol = MockStorageService()
    ) {
        self.ingredientService = ingredientService
        self.postService = postService
        self.storageService = storageService
    }

    var canPublish: Bool {
        !trimmedTitle.isEmpty &&
        hasAtLeastOneIngredient &&
        hasAtLeastOneStep &&
        !selectedImages.isEmpty
    }

    var remainingImageSlots: Int {
        max(0, maxImages - selectedImages.count)
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func addIngredientLine() {
        ingredientDrafts.append(RecipeIngredientDraft())
        clearTransientMessages()
    }

    func updateIngredientText(_ value: String, for ingredientID: UUID) {
        guard let index = ingredientDrafts.firstIndex(where: { $0.id == ingredientID }) else { return }
        ingredientDrafts[index].text = value
        clearTransientMessages()
    }

    func removeIngredientLine(_ ingredientID: UUID) {
        ingredientDrafts.removeAll { $0.id == ingredientID }
        if ingredientDrafts.isEmpty {
            ingredientDrafts = [RecipeIngredientDraft()]
        }
        clearTransientMessages()
    }

    func moveIngredients(fromOffsets source: IndexSet, toOffset destination: Int) {
        ingredientDrafts.move(fromOffsets: source, toOffset: destination)
        clearTransientMessages()
    }

    func setIngredientLines(_ lines: [String]) {
        let drafts = lines.map { RecipeIngredientDraft(text: $0) }
        ingredientDrafts = drafts.isEmpty ? [RecipeIngredientDraft()] : drafts
        clearTransientMessages()
    }

    var hasUnsavedDraftContent: Bool {
        !trimmedTitle.isEmpty ||
        !servingsText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        ingredientDrafts.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ||
        stepDrafts.contains { !$0.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ||
        !selectedImages.isEmpty
    }

    var containsImportedReviewItems: Bool {
        ingredientDrafts.contains(where: \.needsReview)
    }

    @discardableResult
    func applyImportedRecipeDraft(_ draft: ImportedRecipeDraft) -> Bool {
        let normalizedDraft = normalizeImportedDraft(draft)
        let hasMeaningfulContent =
            !normalizedDraft.title.isEmpty ||
            normalizedDraft.servings != nil ||
            normalizedDraft.ingredients.contains { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ||
            normalizedDraft.steps.contains { !$0.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        guard hasMeaningfulContent else {
            validationMessage = AppStrings(language: language).importRecipeUseFailed
            successMessage = nil
            importedDraftMessage = nil
            return false
        }

        recipeTitle = normalizedDraft.title
        servingsText = normalizedDraft.servings.map(String.init) ?? ""
        ingredientDrafts = mapImportedIngredients(normalizedDraft.ingredients)
        stepDrafts = mapImportedSteps(normalizedDraft.steps)
        validationMessage = nil
        successMessage = nil
        publishStatusMessage = nil
        importedDraftMessage = AppStrings(language: language).importRecipeAppliedMessage
        return true
    }

    func addStep() {
        stepDrafts.append(RecipeStepDraft(order: stepDrafts.count + 1))
        clearTransientMessages()
    }

    func removeStep(_ stepID: String) {
        guard stepDrafts.count > 1 else { return }
        stepDrafts.removeAll { $0.id == stepID }
        normalizeStepOrder()
        clearTransientMessages()
    }

    func updateStepInstruction(_ value: String, for stepID: String) {
        guard let index = stepDrafts.firstIndex(where: { $0.id == stepID }) else { return }
        stepDrafts[index].instruction = value
        clearTransientMessages()
    }

    func updateStepDuration(_ value: String, for stepID: String) {
        guard let index = stepDrafts.firstIndex(where: { $0.id == stepID }) else { return }
        stepDrafts[index].durationText = value
        clearTransientMessages()
    }

    func addImageData(_ imageData: Data) {
        guard selectedImages.count < maxImages,
              let image = UIImage(data: imageData) else { return }

        selectedImages.append(SelectedRecipeImage(image: image, originalData: imageData))
        clearTransientMessages()
    }

    func addImageData(_ imageData: [Data]) {
        imageData.forEach { addImageData($0) }
    }

    func removeImage(_ image: SelectedRecipeImage) {
        selectedImages.removeAll { $0.id == image.id }
        clearTransientMessages()
    }

    func presentPhotoMessage(_ message: String) {
        validationMessage = message
        successMessage = nil
        publishStatusMessage = nil
    }

    func loadExistingRecipe(_ post: RecipePost) {
        recipeTitle = post.recipeTitle
        servingsText = post.servings.map(String.init) ?? ""
        ingredientDrafts = post.recipeIngredients.isEmpty
            ? [RecipeIngredientDraft()]
            : post.recipeIngredients.map { RecipeIngredientDraft(id: $0.id, text: $0.text) }
        stepDrafts = post.recipeSteps.isEmpty
            ? [RecipeStepDraft(order: 1)]
            : post.recipeSteps
                .sorted { $0.order < $1.order }
                .map {
                    RecipeStepDraft(
                        id: $0.id,
                        order: $0.order,
                        instruction: $0.instruction,
                        durationText: $0.durationMinutes.map(String.init) ?? ""
                    )
                }
        clearTransientMessages()
        importedDraftMessage = nil
    }

    @discardableResult
    func publish(author: User) async -> Bool {
        guard canPublish else {
            validationMessage = validationText
            successMessage = nil
            return false
        }

        guard validateStructuredFields() else {
            successMessage = nil
            return false
        }

        guard !isPublishing else { return false }
        isPublishing = true
        validationMessage = nil
        successMessage = nil
        publishStatusMessage = AppStrings(language: language).createPublishPreparingImages

        let postID = UUID().uuidString
        let compressedImages = selectedImages.compactMap { compressedJPEGData(from: $0.image) }

        guard compressedImages.count == selectedImages.count else {
            validationMessage = AppStrings(language: language).createImagePrepareError
            publishStatusMessage = nil
            isPublishing = false
            return false
        }

        publishStatusMessage = AppStrings(language: language).createPublishUpload

        let imageURLs: [String]
        do {
            imageURLs = try await storageService.uploadImages(
                compressedImages,
                userID: author.id,
                postID: postID
            )
        } catch {
            validationMessage = AppStrings(language: language).createImageUploadError
            publishStatusMessage = nil
            isPublishing = false
            return false
        }

        publishStatusMessage = AppStrings(language: language).createPublishSave

        let structuredIngredients = buildStructuredIngredients()
        let structuredSteps = buildStructuredSteps()
        let post = RecipePost(
            id: postID,
            author: author,
            recipeTitle: trimmedTitle,
            recipeDescription: structuredSteps.first?.instruction ?? "",
            images: fallbackImageIdentifiers(count: selectedImages.count),
            imageURLs: imageURLs,
            servings: parsedServings,
            structuredIngredients: structuredIngredients,
            structuredSteps: structuredSteps,
            ingredients: structuredIngredients.map(\.legacyIngredient),
            stepsPreview: stepsPreview,
            likeCount: 0,
            commentCount: 0,
            createdAt: Date(),
            isLikedByCurrentUser: false
        )

        do {
            _ = try await postService.savePost(post)
            resetForm()
            successMessage = AppStrings(language: language).createPublishSuccess
            isPublishing = false
            publishStatusMessage = nil
            return true
        } catch {
            validationMessage = AppStrings(language: language).createPublishError
            publishStatusMessage = nil
            isPublishing = false
            return false
        }
    }

    func fillPreviewData() {
        recipeTitle = "Herbed Tomato Toast"
        servingsText = "4"
        ingredientDrafts = [
            RecipeIngredientDraft(text: "4 slices sourdough"),
            RecipeIngredientDraft(text: "2 ripe tomatoes"),
            RecipeIngredientDraft(text: "2 tbsp olive oil"),
            RecipeIngredientDraft(text: "A handful of basil")
        ]
        stepDrafts = [
            RecipeStepDraft(order: 1, instruction: "Toast the sourdough until the edges are deeply golden.", durationText: "8"),
            RecipeStepDraft(order: 2, instruction: "Rub with garlic, layer tomatoes, and finish with basil and olive oil.")
        ]
        selectedImages = [
            previewImage(color: UIColor(red: 0.74, green: 0.42, blue: 0.31, alpha: 1)),
            previewImage(color: UIColor(red: 0.42, green: 0.56, blue: 0.44, alpha: 1))
        ]
    }

    private var trimmedTitle: String {
        recipeTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var parsedServings: Int? {
        let trimmed = servingsText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Int(trimmed)
    }

    private var hasAtLeastOneIngredient: Bool {
        ingredientDrafts.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private var hasAtLeastOneStep: Bool {
        stepDrafts.contains { !$0.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private var stepsPreview: String {
        let instructions = stepDrafts
            .map { $0.instruction.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let preview = instructions.prefix(2).joined(separator: " ")
        return preview.isEmpty ? "A newly added recipe, ready for its first notes." : preview
    }

    private var validationText: String {
        let strings = AppStrings(language: language)
        if trimmedTitle.isEmpty {
            return strings.createValidationTitle
        }

        if !hasAtLeastOneIngredient {
            return strings.createValidationIngredient
        }

        if !hasAtLeastOneStep {
            return strings.createValidationStep
        }

        if selectedImages.isEmpty {
            return strings.createValidationImage
        }

        return strings.createValidationGeneric
    }

    private func resetForm() {
        recipeTitle = ""
        servingsText = ""
        ingredientDrafts = [RecipeIngredientDraft()]
        stepDrafts = [RecipeStepDraft(order: 1)]
        selectedImages = []
        validationMessage = nil
        publishStatusMessage = nil
        isPublishing = false
        importedDraftMessage = nil
    }

    private func clearTransientMessages() {
        validationMessage = nil
        successMessage = nil
    }

    private func validateStructuredFields() -> Bool {
        let strings = AppStrings(language: language)

        if let servings = parsedServings, servings <= 0 {
            validationMessage = strings.createValidationServings
            return false
        }

        for step in stepDrafts {
            let durationText = step.durationText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !durationText.isEmpty {
                guard let duration = Int(durationText), duration > 0 else {
                    validationMessage = strings.createValidationStepDuration
                    return false
                }
            }
        }

        return true
    }

    private func buildStructuredIngredients() -> [RecipeIngredient] {
        ingredientDrafts
            .map { RecipeIngredient(id: $0.id, text: $0.text) }
            .filter { !$0.text.isEmpty }
    }

    private func buildStructuredSteps() -> [RecipeStep] {
        stepDrafts
            .map { draft in
                RecipeStep(
                    id: draft.id,
                    order: draft.order,
                    instruction: draft.instruction,
                    durationMinutes: Int(draft.durationText.trimmingCharacters(in: .whitespacesAndNewlines))
                )
            }
            .filter { !$0.instruction.isEmpty }
    }

    private func normalizeStepOrder() {
        stepDrafts = stepDrafts.enumerated().map { index, draft in
            RecipeStepDraft(
                id: draft.id,
                order: index + 1,
                instruction: draft.instruction,
                durationText: draft.durationText
            )
        }
    }

    private func normalizeImportedDraft(_ draft: ImportedRecipeDraft) -> ImportedRecipeDraft {
        ImportedRecipeDraft(
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            servings: draft.servings,
            ingredients: draft.ingredients,
            steps: draft.steps
                .sorted { $0.order < $1.order }
                .filter { !$0.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty },
            warnings: draft.warnings
        )
    }

    private func mapImportedIngredients(_ ingredients: [ImportedIngredientDraft]) -> [RecipeIngredientDraft] {
        let mappedDrafts = ingredients.compactMap { ingredient -> RecipeIngredientDraft? in
            let ingredientName = matchedIngredientName(for: ingredient)
            let line = composeIngredientLine(
                quantity: ingredient.quantity,
                unit: ingredient.unit,
                name: ingredientName
            )

            guard !line.isEmpty else { return nil }

            let isMatched = isIngredientCatalogMatch(for: ingredient.name)
            return RecipeIngredientDraft(text: line, needsReview: !isMatched)
        }

        return mappedDrafts.isEmpty ? [RecipeIngredientDraft(needsReview: true)] : mappedDrafts
    }

    private func mapImportedSteps(_ steps: [ImportedStepDraft]) -> [RecipeStepDraft] {
        let mappedSteps = steps
            .sorted { $0.order < $1.order }
            .compactMap { step -> RecipeStepDraft? in
                let instruction = step.instruction.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !instruction.isEmpty else { return nil }

                return RecipeStepDraft(
                    order: step.order,
                    instruction: instruction,
                    durationText: step.durationMinutes.map(String.init) ?? ""
                )
            }

        guard !mappedSteps.isEmpty else {
            return [RecipeStepDraft(order: 1)]
        }

        return mappedSteps.enumerated().map { index, draft in
            RecipeStepDraft(
                id: draft.id,
                order: index + 1,
                instruction: draft.instruction,
                durationText: draft.durationText
            )
        }
    }

    private func matchedIngredientName(for ingredient: ImportedIngredientDraft) -> String {
        let trimmedName = ingredient.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return ""
        }

        let normalizedQuery = Ingredient.normalizedSearchText(from: trimmedName)
        let matches = ingredientService.localSuggestions(for: trimmedName, limit: 8)
        if let exactMatch = matches.first(where: { candidate in
            candidate.searchableTerms.contains { term in
                Ingredient.normalizedSearchText(from: term) == normalizedQuery
            }
        }) {
            return exactMatch.localizedName(for: language)
        }

        return trimmedName
    }

    private func isIngredientCatalogMatch(for ingredientName: String) -> Bool {
        let trimmedName = ingredientName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return false }

        let normalizedQuery = Ingredient.normalizedSearchText(from: trimmedName)
        return ingredientService.localSuggestions(for: trimmedName, limit: 8).contains { candidate in
            candidate.searchableTerms.contains { term in
                Ingredient.normalizedSearchText(from: term) == normalizedQuery
            }
        }
    }

    private func composeIngredientLine(quantity: String?, unit: String?, name: String) -> String {
        [quantity, unit, name]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    private func fallbackImageIdentifiers(count: Int) -> [String] {
        let themes = RecipeImageTheme.allCases.map(\.rawValue)
        return (0..<max(1, count)).map { themes[$0 % themes.count] }
    }

    private func compressedJPEGData(from image: UIImage) -> Data? {
        let resizedImage = resized(image, maxDimension: 1_600)
        return resizedImage.jpegData(compressionQuality: 0.78)
    }

    private func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longestSide = max(size.width, size.height)

        guard longestSide > maxDimension else {
            return image
        }

        let scale = maxDimension / longestSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)

        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    private func previewImage(color: UIColor) -> SelectedRecipeImage {
        let size = CGSize(width: 900, height: 700)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }

        return SelectedRecipeImage(
            image: image,
            originalData: image.jpegData(compressionQuality: 0.8) ?? Data()
        )
    }
}

extension CreatePostViewModel {
    struct RecipeIngredientDraft: Identifiable, Equatable {
        let id: UUID
        var text: String
        var needsReview: Bool

        init(id: UUID = UUID(), text: String = "", needsReview: Bool = false) {
            self.id = id
            self.text = text
            self.needsReview = needsReview
        }
    }

    struct RecipeStepDraft: Identifiable, Equatable {
        let id: String
        var order: Int
        var instruction: String
        var durationText: String

        init(
            id: String = UUID().uuidString,
            order: Int,
            instruction: String = "",
            durationText: String = ""
        ) {
            self.id = id
            self.order = order
            self.instruction = instruction
            self.durationText = durationText
        }
    }
}
