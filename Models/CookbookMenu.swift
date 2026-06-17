import Foundation

struct CookbookMenu: Identifiable, Equatable, Codable {
    let id: String
    var name: String
    let createdAt: Date
    var updatedAt: Date
    var recipeCount: Int

    init(
        id: String = UUID().uuidString,
        name: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        recipeCount: Int = 0
    ) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.recipeCount = max(0, recipeCount)
    }

    func renamed(to newName: String) -> CookbookMenu {
        CookbookMenu(
            id: id,
            name: newName.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: createdAt,
            updatedAt: Date(),
            recipeCount: recipeCount
        )
    }

    func updatingRecipeCount(by delta: Int) -> CookbookMenu {
        CookbookMenu(
            id: id,
            name: name,
            createdAt: createdAt,
            updatedAt: Date(),
            recipeCount: max(0, recipeCount + delta)
        )
    }
}
