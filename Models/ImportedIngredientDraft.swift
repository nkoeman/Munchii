import Foundation

struct ImportedIngredientDraft: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var quantity: String?
    var unit: String?
    var originalText: String?

    init(
        id: UUID = UUID(),
        name: String = "",
        quantity: String? = nil,
        unit: String? = nil,
        originalText: String? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity?.nilIfBlank
        self.unit = unit?.nilIfBlank
        self.originalText = originalText?.nilIfBlank
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
