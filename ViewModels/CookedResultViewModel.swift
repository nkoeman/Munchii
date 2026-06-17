import Foundation
import UIKit

@MainActor
final class CookedResultViewModel: ObservableObject {
    @Published private(set) var selectedImages: [SelectedRecipeImage] = []
    @Published var caption = ""
    @Published private(set) var validationMessage: String?
    @Published private(set) var isPublishing = false

    private let postService: PostServiceProtocol
    private let storageService: StorageServiceProtocol
    private let cookbookService: CookbookServiceProtocol
    private let maxImages = 5
    private var language: AppLanguage = .english

    init(
        postService: PostServiceProtocol = FeedService.shared,
        storageService: StorageServiceProtocol = MockStorageService(),
        cookbookService: CookbookServiceProtocol = MockCookbookService()
    ) {
        self.postService = postService
        self.storageService = storageService
        self.cookbookService = cookbookService
    }

    var remainingImageSlots: Int {
        max(0, maxImages - selectedImages.count)
    }

    var canPublish: Bool {
        !selectedImages.isEmpty && !isPublishing
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func addImageData(_ imageData: Data) {
        guard selectedImages.count < maxImages,
              let image = UIImage(data: imageData) else { return }

        selectedImages.append(SelectedRecipeImage(image: image, originalData: imageData))
        validationMessage = nil
    }

    func addImageData(_ imageData: [Data]) {
        imageData.forEach(addImageData)
    }

    func removeImage(_ image: SelectedRecipeImage) {
        selectedImages.removeAll { $0.id == image.id }
        validationMessage = nil
    }

    func presentPhotoMessage(_ message: String) {
        validationMessage = message
    }

    func publish(author: User, originalRecipe: RecipePost) async -> Bool {
        guard canPublish else {
            validationMessage = AppStrings(language: language).cookedResultValidationImage
            return false
        }

        isPublishing = true
        validationMessage = nil
        let postID = UUID().uuidString
        let compressedImages = selectedImages.compactMap { compressedJPEGData(from: $0.image) }

        guard compressedImages.count == selectedImages.count else {
            validationMessage = AppStrings(language: language).createImagePrepareError
            isPublishing = false
            return false
        }

        let imageURLs: [String]
        do {
            imageURLs = try await storageService.uploadImages(
                compressedImages,
                userID: author.id,
                postID: postID
            )
        } catch {
            validationMessage = AppStrings(language: language).createImageUploadError
            isPublishing = false
            return false
        }

        let trimmedCaption = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        let cookedPost = RecipePost(
            id: postID,
            author: author,
            postType: .cookedRecipe,
            recipeTitle: originalRecipe.recipeTitle,
            recipeDescription: trimmedCaption,
            caption: trimmedCaption,
            images: fallbackImageIdentifiers(count: selectedImages.count),
            imageURLs: imageURLs,
            servings: originalRecipe.servings,
            structuredIngredients: [],
            structuredSteps: [],
            ingredients: [],
            stepsPreview: trimmedCaption,
            likeCount: 0,
            commentCount: 0,
            createdAt: Date(),
            originalRecipeID: originalRecipe.id,
            originalRecipeAuthorID: originalRecipe.author.id,
            originalRecipeTitle: originalRecipe.recipeTitle,
            originalRecipeAuthorUsername: originalRecipe.author.displayUsername,
            originalRecipeImageURL: originalRecipe.imageURLs.first,
            isLikedByCurrentUser: false
        )

        do {
            _ = try await postService.savePost(cookedPost)
            try await cookbookService.markRecipeCooked(
                userID: author.id,
                recipeID: originalRecipe.id,
                cookedPostID: cookedPost.id
            )
            selectedImages = []
            caption = ""
            isPublishing = false
            return true
        } catch {
            validationMessage = AppStrings(language: language).cookedResultPublishError
            isPublishing = false
            return false
        }
    }

    private func compressedJPEGData(from image: UIImage) -> Data? {
        let maxDimension: CGFloat = 1800
        let resizedImage = image.downscaledIfNeeded(maxDimension: maxDimension)
        return resizedImage.jpegData(compressionQuality: 0.82)
    }

    private func fallbackImageIdentifiers(count: Int) -> [String] {
        let placeholders = storageService.placeholderImageIdentifiers()
        guard !placeholders.isEmpty else {
            return Array(repeating: RecipeImageTheme.garden.rawValue, count: max(1, count))
        }

        return (0..<max(1, count)).map { placeholders[$0 % placeholders.count] }
    }
}

private extension UIImage {
    func downscaledIfNeeded(maxDimension: CGFloat) -> UIImage {
        let longestSide = max(size.width, size.height)
        guard longestSide > maxDimension else { return self }

        let scaleRatio = maxDimension / longestSide
        let newSize = CGSize(width: size.width * scaleRatio, height: size.height * scaleRatio)
        let renderer = UIGraphicsImageRenderer(size: newSize)

        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

