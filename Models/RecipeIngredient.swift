import Foundation

struct RecipeIngredient: Identifiable, Equatable, Codable {
    var id: UUID
    var text: String

    init(id: UUID = UUID(), text: String) {
        self.id = id
        self.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var displayLine: String {
        text
    }

    func scaledText(from originalServings: Int, to targetServings: Int) -> String {
        guard
            originalServings > 0,
            targetServings > 0,
            let quantityRange = leadingQuantityRange,
            let originalQuantity = parsedQuantity(from: String(text[quantityRange]))
        else {
            return text
        }

        let scaledQuantity = (originalQuantity / Double(originalServings)) * Double(targetServings)
        let formattedQuantity = Self.formatQuantity(scaledQuantity)
        return text.replacingCharacters(in: quantityRange, with: formattedQuantity)
    }

    var legacyIngredient: Ingredient {
        Ingredient(
            id: id.uuidString,
            displayName: text,
            nameNl: nil,
            normalizedName: Ingredient.normalizedSearchText(from: text)
        )
    }

    static func fromLegacyIngredient(_ ingredient: Ingredient) -> RecipeIngredient {
        let name = ingredient.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = ingredient.amount.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = [amount, name]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return RecipeIngredient(
            id: UUID(uuidString: ingredient.id) ?? UUID(),
            text: text.isEmpty ? name : text
        )
    }

    private var leadingQuantityRange: Range<String.Index>? {
        let pattern = #"^\s*((?:\d+\s+)?\d+/\d+|\d+(?:[.,]\d+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let fullRange = NSRange(text.startIndex..<text.endIndex, in: text)
        guard
            let match = regex.firstMatch(in: text, options: [], range: fullRange),
            let quantityRange = Range(match.range(at: 1), in: text)
        else {
            return nil
        }

        return quantityRange
    }

    private func parsedQuantity(from rawValue: String) -> Double? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.contains(" "), trimmed.contains("/") {
            let parts = trimmed.split(separator: " ", maxSplits: 1).map(String.init)
            guard
                parts.count == 2,
                let whole = Double(parts[0].replacingOccurrences(of: ",", with: ".")),
                let fraction = fractionValue(parts[1])
            else {
                return nil
            }

            return whole + fraction
        }

        if trimmed.contains("/") {
            return fractionValue(trimmed)
        }

        return Double(trimmed.replacingOccurrences(of: ",", with: "."))
    }

    private func fractionValue(_ rawValue: String) -> Double? {
        let parts = rawValue.split(separator: "/").map(String.init)
        guard
            parts.count == 2,
            let numerator = Double(parts[0].replacingOccurrences(of: ",", with: ".")),
            let denominator = Double(parts[1].replacingOccurrences(of: ",", with: ".")),
            denominator != 0
        else {
            return nil
        }

        return numerator / denominator
    }

    private static func formatQuantity(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }
}
