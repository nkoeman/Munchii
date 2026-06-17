import Foundation

protocol OnboardingServiceProtocol: AnyObject {
    func fetchOnboardingAnswers(for userID: User.ID) async throws -> OnboardingAnswers?
    func saveOnboardingAnswers(_ answers: OnboardingAnswers, for userID: User.ID) async throws
}
