import Foundation

struct OnboardingAnswers: Equatable, Codable {
    var userID: User.ID?
    var favoriteCuisine: String?
    var cookingLevel: String?
    var kitchenStyle: String?
    var completedAt: Date?

    var isComplete: Bool {
        favoriteCuisine != nil && cookingLevel != nil && kitchenStyle != nil
    }
}
