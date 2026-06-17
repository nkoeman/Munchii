import Foundation

struct ImportedStepDraft: Identifiable, Codable, Equatable {
    var id: UUID
    var order: Int
    var instruction: String
    var durationMinutes: Int?
    var originalText: String?

    init(
        id: UUID = UUID(),
        order: Int,
        instruction: String = "",
        durationMinutes: Int? = nil,
        originalText: String? = nil
    ) {
        self.id = id
        self.order = order
        self.instruction = instruction
        self.durationMinutes = durationMinutes
        self.originalText = originalText?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
    }
}

private extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
