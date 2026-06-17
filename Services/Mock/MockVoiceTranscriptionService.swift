import Foundation

final class MockVoiceTranscriptionService: VoiceTranscriptionServiceProtocol {
    func transcribeAudio(fileURL: URL, language: AppLanguage) async throws -> String {
        switch language {
        case .english:
            return """
            Creamy tomato pasta. Serves four. Use three hundred grams of pasta, four tomatoes, two tablespoons of olive oil, one clove of garlic, and salt to taste. Boil the pasta for ten minutes. Stir the tomatoes, garlic, and olive oil together, then fold everything through the pasta and serve warm.
            """
        case .dutch:
            return """
            Romige tomatenpasta. Voor vier personen. Gebruik driehonderd gram pasta, vier tomaten, twee eetlepels olijfolie, één teen knoflook en zout naar smaak. Kook de pasta tien minuten. Roer de tomaten, knoflook en olijfolie door elkaar en schep alles daarna door de pasta. Serveer warm.
            """
        }
    }
}
