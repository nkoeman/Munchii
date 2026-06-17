import Foundation

final class HybridIngredientService: IngredientServiceProtocol {
    private let localService: IngredientServiceProtocol
    private let remoteService: IngredientServiceProtocol
    private let localLimit = 12

    init(
        localService: IngredientServiceProtocol = LocalIngredientService(),
        remoteService: IngredientServiceProtocol = FirestoreIngredientService()
    ) {
        self.localService = localService
        self.remoteService = remoteService
    }

    func localSuggestions(for query: String, limit: Int) -> [Ingredient] {
        let normalizedQuery = Ingredient.normalizedSearchText(from: query)

        if normalizedQuery.isEmpty {
            return localService.localSuggestions(for: "", limit: limit)
        }

        if normalizedQuery.count <= 2 {
            return localService.localSuggestions(for: normalizedQuery, limit: limit)
        }

        return localService.localSuggestions(for: normalizedQuery, limit: max(limit, localLimit))
    }

    func searchIngredients(matching query: String, limit: Int) async throws -> [Ingredient] {
        let normalizedQuery = Ingredient.normalizedSearchText(from: query)

        guard !normalizedQuery.isEmpty else {
            return localService.localSuggestions(for: "", limit: limit)
        }

        if normalizedQuery.count <= 2 {
            return localService.localSuggestions(for: normalizedQuery, limit: limit)
        }

        let localResults = localService.localSuggestions(for: normalizedQuery, limit: max(limit, localLimit))

        do {
            let remoteResults = try await remoteService.searchIngredients(matching: normalizedQuery, limit: limit)
            return IngredientResultSorter.mergeDeduplicated(localResults + remoteResults, query: normalizedQuery, limit: limit)
        } catch {
            return Array(localResults.prefix(limit))
        }
    }
}
