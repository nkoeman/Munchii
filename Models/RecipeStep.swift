import Foundation

struct RecipeStep: Identifiable, Equatable, Codable {
    let id: String
    let order: Int
    let instruction: String
    let durationMinutes: Int?

    init(
        id: String = UUID().uuidString,
        order: Int,
        instruction: String,
        durationMinutes: Int? = nil
    ) {
        self.id = id
        self.order = order
        self.instruction = instruction.trimmingCharacters(in: .whitespacesAndNewlines)
        self.durationMinutes = durationMinutes
    }
}
