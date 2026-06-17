import Foundation

final class LocalIngredientService: IngredientServiceProtocol {
    private let bundle: Bundle
    private let resourceName: String
    private let fallbackIngredients: [Ingredient]
    private var cachedIngredients: [Ingredient]?

    init(
        bundle: Bundle = .main,
        resourceName: String = "plated_ingredients_nl_2000",
        fallbackIngredients: [Ingredient] = IngredientCatalogFallback.ingredients
    ) {
        self.bundle = bundle
        self.resourceName = resourceName
        self.fallbackIngredients = fallbackIngredients
    }

    func localSuggestions(for query: String, limit: Int) -> [Ingredient] {
        let ingredients = activeIngredients()
        let normalizedQuery = Ingredient.normalizedSearchText(from: query)

        guard !normalizedQuery.isEmpty else {
            return Array(
                ingredients
                    .sorted(by: IngredientResultSorter.compare)
                    .prefix(limit)
            )
        }

        return Array(
            ingredients
                .filter { $0.matches(query: normalizedQuery) }
                .sorted { IngredientResultSorter.compare(lhs: $0, rhs: $1, query: normalizedQuery) }
                .prefix(limit)
        )
    }

    func searchIngredients(matching query: String, limit: Int) async throws -> [Ingredient] {
        localSuggestions(for: query, limit: limit)
    }

    private func activeIngredients() -> [Ingredient] {
        loadIngredientsIfNeeded().filter(\.isActive)
    }

    private func loadIngredientsIfNeeded() -> [Ingredient] {
        if let cachedIngredients {
            return cachedIngredients
        }

        let loadedIngredients = loadBundledIngredients() ?? fallbackIngredients
        cachedIngredients = loadedIngredients
        return loadedIngredients
    }

    private func loadBundledIngredients() -> [Ingredient]? {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json"),
              let data = try? Data(contentsOf: url)
        else {
            return nil
        }

        return try? JSONDecoder().decode(LocalIngredientPayload.self, from: data).ingredients
    }
}

private struct LocalIngredientPayload: Decodable {
    let ingredients: [Ingredient]

    init(from decoder: Decoder) throws {
        if let container = try? decoder.singleValueContainer(),
           let rawIngredients = try? container.decode([Ingredient].self) {
            ingredients = rawIngredients
            return
        }

        let wrappedContainer = try decoder.container(keyedBy: CodingKeys.self)
        ingredients = try wrappedContainer.decode([Ingredient].self, forKey: .ingredients)
    }

    private enum CodingKeys: String, CodingKey {
        case ingredients
    }
}

enum IngredientResultSorter {
    static func compare(lhs: Ingredient, rhs: Ingredient) -> Bool {
        if lhs.popularityScore == rhs.popularityScore {
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }

        return lhs.popularityScore > rhs.popularityScore
    }

    static func compare(lhs: Ingredient, rhs: Ingredient, query: String) -> Bool {
        let lhsPriority = lhs.matchPriority(for: query)
        let rhsPriority = rhs.matchPriority(for: query)

        if lhsPriority != rhsPriority {
            return lhsPriority < rhsPriority
        }

        if lhs.popularityScore != rhs.popularityScore {
            return lhs.popularityScore > rhs.popularityScore
        }

        return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
    }

    static func mergeDeduplicated(_ ingredients: [Ingredient], query: String, limit: Int) -> [Ingredient] {
        let grouped = Dictionary(grouping: ingredients) { ingredient in
            ingredient.normalizedName.isEmpty ? ingredient.id : ingredient.normalizedName
        }

        let deduplicated = grouped.compactMap { _, matches in
            matches.sorted { compare(lhs: $0, rhs: $1, query: query) }.first
        }

        return Array(
            deduplicated
                .sorted { compare(lhs: $0, rhs: $1, query: query) }
                .prefix(limit)
        )
    }
}
