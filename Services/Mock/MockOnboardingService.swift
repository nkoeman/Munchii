import Foundation

final class MockOnboardingService: OnboardingServiceProtocol {
    private var answersByUserID: [User.ID: OnboardingAnswers] = [:]

    func fetchOnboardingAnswers(for userID: User.ID) async throws -> OnboardingAnswers? {
        answersByUserID[userID]
    }

    func saveOnboardingAnswers(_ answers: OnboardingAnswers, for userID: User.ID) async throws {
        var savedAnswers = answers
        savedAnswers.userID = userID

        if savedAnswers.isComplete, savedAnswers.completedAt == nil {
            savedAnswers.completedAt = Date()
        }

        answersByUserID[userID] = savedAnswers
    }
}
