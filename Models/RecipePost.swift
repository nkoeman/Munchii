import Foundation

struct ScaledRecipeIngredient: Identifiable, Equatable {
    let id: UUID
    let text: String
}

enum RecipeImageTheme: String, CaseIterable, Codable {
    case garden
    case hearth
    case citrus
    case grain
    case berry
    case broth
    case pastry
    case market
}

enum RecipePostType: String, CaseIterable, Codable {
    case originalRecipe
    case cookedRecipe
}

struct RecipePost: Identifiable, Equatable, Codable {
    let id: String
    var author: User
    let postType: RecipePostType
    let recipeTitle: String
    let recipeDescription: String
    let caption: String
    let images: [String]
    let imageURLs: [String]
    let servings: Int?
    let structuredIngredients: [RecipeIngredient]
    let structuredSteps: [RecipeStep]
    let legacyIngredients: [Ingredient]
    let legacyStepsText: String
    var likeCount: Int
    var commentCount: Int
    let createdAt: Date
    let originalRecipeID: String?
    let originalRecipeAuthorID: String?
    let originalRecipeTitle: String?
    let originalRecipeAuthorUsername: String?
    let originalRecipeImageURL: String?
    var isLikedByCurrentUser: Bool
    var isSavedByCurrentUser: Bool

    init(
        id: String = UUID().uuidString,
        author: User,
        postType: RecipePostType = .originalRecipe,
        recipeTitle: String,
        recipeDescription: String = "",
        caption: String? = nil,
        images: [String],
        imageURLs: [String] = [],
        servings: Int? = nil,
        structuredIngredients: [RecipeIngredient] = [],
        structuredSteps: [RecipeStep] = [],
        ingredients: [Ingredient],
        stepsPreview: String,
        likeCount: Int,
        commentCount: Int,
        createdAt: Date,
        originalRecipeID: String? = nil,
        originalRecipeAuthorID: String? = nil,
        originalRecipeTitle: String? = nil,
        originalRecipeAuthorUsername: String? = nil,
        originalRecipeImageURL: String? = nil,
        isLikedByCurrentUser: Bool = false,
        isSavedByCurrentUser: Bool = false
    ) {
        self.id = id
        self.author = author
        self.postType = postType
        self.recipeTitle = recipeTitle
        self.recipeDescription = recipeDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        self.caption = (caption ?? recipeDescription).trimmingCharacters(in: .whitespacesAndNewlines)
        self.images = images
        self.imageURLs = imageURLs
        self.servings = servings
        self.structuredIngredients = structuredIngredients
        self.structuredSteps = structuredSteps.sorted { $0.order < $1.order }
        self.legacyIngredients = ingredients
        self.legacyStepsText = stepsPreview
        self.likeCount = likeCount
        self.commentCount = commentCount
        self.createdAt = createdAt
        self.originalRecipeID = originalRecipeID
        self.originalRecipeAuthorID = originalRecipeAuthorID
        self.originalRecipeTitle = originalRecipeTitle?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.originalRecipeAuthorUsername = originalRecipeAuthorUsername?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.originalRecipeImageURL = originalRecipeImageURL?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isLikedByCurrentUser = isLikedByCurrentUser
        self.isSavedByCurrentUser = isSavedByCurrentUser
    }

    var authorID: User.ID {
        author.id
    }

    func isOwned(by userID: User.ID?) -> Bool {
        guard let userID else { return false }
        return author.id == userID
    }

    var primaryImageIdentifier: String {
        images.first ?? RecipeImageTheme.garden.rawValue
    }

    var isCookedResult: Bool {
        postType == .cookedRecipe
    }

    var hasOriginalRecipeAttribution: Bool {
        isCookedResult &&
        originalRecipeID != nil &&
        !(originalRecipeTitle?.isEmpty ?? true)
    }

    var originalRecipeDisplayUsername: String? {
        guard let originalRecipeAuthorUsername else { return nil }
        let trimmed = originalRecipeAuthorUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return trimmed.hasPrefix("@") ? trimmed : "@\(trimmed)"
    }

    var displayCaption: String {
        let trimmedCaption = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedCaption.isEmpty {
            return trimmedCaption
        }

        return recipeDescription.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var ingredients: [Ingredient] {
        recipeIngredients.map(\.legacyIngredient)
    }

    var recipeIngredients: [RecipeIngredient] {
        if !structuredIngredients.isEmpty {
            return structuredIngredients
        }

        return legacyIngredients.map(RecipeIngredient.fromLegacyIngredient)
    }

    var recipeSteps: [RecipeStep] {
        if !structuredSteps.isEmpty {
            return structuredSteps
        }

        let fragments = legacyStepsText
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if fragments.isEmpty {
            let fallback = legacyStepsText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !fallback.isEmpty else { return [] }
            return [RecipeStep(order: 1, instruction: fallback)]
        }

        return fragments.enumerated().map { index, instruction in
            RecipeStep(order: index + 1, instruction: instruction)
        }
    }

    var stepsPreview: String {
        let description = displayCaption
        if !description.isEmpty {
            return description
        }

        if !structuredSteps.isEmpty {
            return structuredSteps
                .sorted { $0.order < $1.order }
                .prefix(2)
                .map(\.instruction)
                .joined(separator: " ")
        }

        return legacyStepsText
    }

    func scaledIngredients(servings targetServings: Int) -> [ScaledRecipeIngredient] {
        let sourceIngredients = recipeIngredients
        guard !sourceIngredients.isEmpty else { return [] }
        guard let originalServings = servings, originalServings > 0 else {
            return sourceIngredients.map { ScaledRecipeIngredient(id: $0.id, text: $0.displayLine) }
        }

        return sourceIngredients.map { ingredient in
            ScaledRecipeIngredient(
                id: ingredient.id,
                text: ingredient.scaledText(from: originalServings, to: targetServings)
            )
        }
    }
}
