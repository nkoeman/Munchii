import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirestoreIngredientService: IngredientServiceProtocol {
    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func localSuggestions(for query: String, limit: Int) -> [Ingredient] {
        _ = query
        _ = limit
        return []
    }

    func searchIngredients(matching query: String, limit: Int) async throws -> [Ingredient] {
        let normalizedQuery = Ingredient.normalizedSearchText(from: query)
        guard normalizedQuery.count >= 3 else { return [] }

        #if canImport(FirebaseFirestore)
        async let normalizedSnapshot = database
            .collection("ingredients")
            .order(by: "normalizedName")
            .whereField("normalizedName", isGreaterThanOrEqualTo: normalizedQuery)
            .whereField("normalizedName", isLessThanOrEqualTo: normalizedQuery + "\u{f8ff}")
            .limit(to: limit)
            .getDocuments()

        async let localizedSnapshot = database
            .collection("ingredients")
            .order(by: "nameNl")
            .whereField("nameNl", isGreaterThanOrEqualTo: normalizedQuery)
            .whereField("nameNl", isLessThanOrEqualTo: normalizedQuery + "\u{f8ff}")
            .limit(to: max(10, limit / 2))
            .getDocuments()

        async let aliasSnapshot = database
            .collection("ingredients")
            .whereField("aliases", arrayContains: query.trimmingCharacters(in: .whitespacesAndNewlines))
            .limit(to: 10)
            .getDocuments()

        let snapshots = try await [normalizedSnapshot, localizedSnapshot, aliasSnapshot]
        let ingredients = snapshots
            .flatMap(\.documents)
            .compactMap { Ingredient.firestoreIngredient(from: $0.data(), id: $0.documentID) }
            .filter { $0.isActive && $0.matches(query: normalizedQuery) }

        return IngredientResultSorter.mergeDeduplicated(ingredients, query: normalizedQuery, limit: limit)
        #else
        return []
        #endif
    }
}
