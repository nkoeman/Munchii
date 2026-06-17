import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

extension User {
    static func firestoreUser(from data: [String: Any], id: String) -> User? {
        let displayName = data["displayName"] as? String ?? "Munchii User"
        let providerValue = data["authProvider"] as? String

        #if canImport(FirebaseFirestore)
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? data["createdAt"] as? Date
        #else
        let createdAt = data["createdAt"] as? Date
        #endif

        return User(
            id: id,
            displayName: displayName,
            username: data["username"] as? String ?? "@\(id.prefix(8))",
            publicUsername: data["publicUsername"] as? String,
            publicUsernameLowercase: data["publicUsernameLowercase"] as? String,
            preferredLanguage: (data["preferredLanguage"] as? String).flatMap(AppLanguage.init(rawValue:)),
            email: data["email"] as? String,
            bio: data["bio"] as? String ?? "",
            avatarInitials: data["avatarInitials"] as? String ?? Self.firestoreInitials(from: displayName),
            avatarPlaceholderIdentifier: data["avatarPlaceholderIdentifier"] as? String,
            profileImageURL: data["profileImageURL"] as? String,
            authProvider: providerValue.flatMap(AuthProvider.init(rawValue:)),
            hasCompletedOnboarding: (data["onboardingCompleted"] as? Bool)
                ?? (data["hasCompletedOnboarding"] as? Bool)
                ?? false,
            createdAt: createdAt,
            postCount: data["postCount"] as? Int ?? 0,
            followerCount: data["followerCount"] as? Int ?? 0,
            followingCount: data["followingCount"] as? Int ?? 0
        )
    }

    private static func firestoreInitials(from name: String) -> String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let value = parts.map(String.init).joined().uppercased()
        return value.isEmpty ? "PU" : value
    }
}

extension RecipePost {
    static func firestorePost(from data: [String: Any], id: String) -> RecipePost? {
        let recipeTitle = (data["recipeTitle"] as? String)
            ?? (data["caption"] as? String)
            ?? (data["originalRecipeTitle"] as? String)
            ?? "Cooked result"
        let postType = (data["postType"] as? String).flatMap(RecipePostType.init(rawValue:)) ?? .originalRecipe

        let authorID = data["authorID"] as? String ?? ""
        let authorDisplayName = data["authorDisplayName"] as? String ?? "Munchii Cook"
        let authorUsername = data["authorUsername"] as? String ?? "@\(authorID.prefix(8))"
        let authorPublicUsername = data["authorPublicUsername"] as? String
        let authorAvatarInitials = data["authorAvatarInitials"] as? String ?? firestoreInitials(from: authorDisplayName)

        #if canImport(FirebaseFirestore)
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
            ?? data["createdAt"] as? Date
            ?? Date()
        #else
        let createdAt = data["createdAt"] as? Date ?? Date()
        #endif

        let author = User(
            id: authorID,
            displayName: authorDisplayName,
            username: authorUsername,
            publicUsername: authorPublicUsername,
            publicUsernameLowercase: data["authorPublicUsernameLowercase"] as? String,
            preferredLanguage: (data["authorPreferredLanguage"] as? String).flatMap(AppLanguage.init(rawValue:)),
            email: data["authorEmail"] as? String,
            bio: data["authorBio"] as? String ?? "",
            avatarInitials: authorAvatarInitials,
            avatarPlaceholderIdentifier: data["authorAvatarPlaceholderIdentifier"] as? String,
            profileImageURL: data["authorProfileImageURL"] as? String
        )

        let ingredientCatalog = (data["ingredientCatalog"] as? [[String: Any]] ?? [])
            .compactMap { Ingredient.firestoreIngredient(from: $0, id: $0["id"] as? String ?? UUID().uuidString) }
        let ingredientNames = data["ingredientNames"] as? [String] ?? []
        let structuredIngredients = (data["ingredients"] as? [[String: Any]] ?? []).compactMap(RecipeIngredient.firestoreIngredient(from:))
        let structuredSteps = (data["steps"] as? [[String: Any]] ?? []).compactMap(RecipeStep.firestoreStep(from:))
        let servings = data["servings"] as? Int
        let description = data["description"] as? String ?? ""

        return RecipePost(
            id: id,
            author: author,
            postType: postType,
            recipeTitle: recipeTitle,
            recipeDescription: description,
            caption: data["caption"] as? String,
            images: data["imagePlaceholders"] as? [String] ?? [RecipeImageTheme.garden.rawValue],
            imageURLs: data["imageURLs"] as? [String] ?? [],
            servings: servings,
            structuredIngredients: structuredIngredients,
            structuredSteps: structuredSteps,
            ingredients: ingredientCatalog.isEmpty ? ingredientNames.map { Ingredient(name: $0) } : ingredientCatalog,
            stepsPreview: data["stepsPreview"] as? String ?? "",
            likeCount: data["likeCount"] as? Int ?? 0,
            commentCount: data["commentCount"] as? Int ?? 0,
            createdAt: createdAt,
            originalRecipeID: data["originalRecipeId"] as? String,
            originalRecipeAuthorID: data["originalRecipeAuthorId"] as? String,
            originalRecipeTitle: data["originalRecipeTitle"] as? String,
            originalRecipeAuthorUsername: data["originalRecipeAuthorUsername"] as? String,
            originalRecipeImageURL: data["originalRecipeImageURL"] as? String,
            isLikedByCurrentUser: false,
            isSavedByCurrentUser: false
        )
    }

    private static func firestoreInitials(from name: String) -> String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let value = parts.map(String.init).joined().uppercased()
        return value.isEmpty ? "PC" : value
    }
}

extension Ingredient {
    static func firestoreIngredient(from data: [String: Any], id: String) -> Ingredient? {
        Ingredient(
            id: data["id"] as? String ?? id,
            displayName: data["displayName"] as? String,
            nameNl: data["nameNl"] as? String,
            normalizedName: data["normalizedName"] as? String,
            category: data["category"] as? String ?? "",
            subcategory: data["subcategory"] as? String ?? "",
            form: data["form"] as? String ?? "",
            aliases: data["aliases"] as? [String] ?? [],
            popularityScore: data["popularityScore"] as? Int ?? 0,
            isActive: data["isActive"] as? Bool ?? true,
            localeTags: data["localeTags"] as? [String] ?? [],
            dietTags: data["dietTags"] as? [String] ?? []
        )
    }
}

extension RecipeIngredient {
    static func firestoreIngredient(from data: [String: Any]) -> RecipeIngredient? {
        if let text = data["text"] as? String {
            let id = (data["id"] as? String).flatMap(UUID.init(uuidString:)) ?? UUID()
            return RecipeIngredient(id: id, text: text)
        }

        guard let ingredientName = data["ingredientName"] as? String else {
            return nil
        }

        let quantityText: String
        if let doubleValue = data["quantity"] as? Double {
            quantityText = formatLegacyQuantity(doubleValue)
        } else if let intValue = data["quantity"] as? Int {
            quantityText = String(intValue)
        } else {
            quantityText = ""
        }

        let unitText = (data["unit"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let text = [quantityText, unitText, ingredientName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let id = (data["id"] as? String).flatMap(UUID.init(uuidString:))
            ?? (data["ingredientId"] as? String).flatMap(UUID.init(uuidString:))
            ?? UUID()

        return RecipeIngredient(id: id, text: text.isEmpty ? ingredientName : text)
    }

    private static func formatLegacyQuantity(_ value: Double) -> String {
        if value.rounded() == value {
            return String(Int(value))
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}

extension RecipeStep {
    static func firestoreStep(from data: [String: Any]) -> RecipeStep? {
        guard let order = data["order"] as? Int,
              let instruction = data["instruction"] as? String else {
            return nil
        }

        return RecipeStep(
            id: data["id"] as? String ?? UUID().uuidString,
            order: order,
            instruction: instruction,
            durationMinutes: data["durationMinutes"] as? Int
        )
    }
}
