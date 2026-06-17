import Foundation

#if canImport(FirebaseFirestore)
import FirebaseFirestore
#endif

final class FirebaseOnboardingService: OnboardingServiceProtocol {
    #if canImport(FirebaseFirestore)
    private let database = Firestore.firestore()
    #endif

    func fetchOnboardingAnswers(for userID: User.ID) async throws -> OnboardingAnswers? {
        #if canImport(FirebaseFirestore)
        let snapshot = try await database
            .collection("onboardingAnswers")
            .document(userID)
            .getDocument()

        guard let data = snapshot.data() else { return nil }

        return OnboardingAnswers(
            userID: userID,
            favoriteCuisine: data["favoriteCuisine"] as? String,
            cookingLevel: data["cookingLevel"] as? String,
            kitchenStyle: data["kitchenStyle"] as? String,
            completedAt: (data["completedAt"] as? Timestamp)?.dateValue() ?? data["completedAt"] as? Date
        )
        #else
        return nil
        #endif
    }

    func saveOnboardingAnswers(_ answers: OnboardingAnswers, for userID: User.ID) async throws {
        #if canImport(FirebaseFirestore)
        var data: [String: Any] = [
            "userID": userID,
            "updatedAt": FieldValue.serverTimestamp()
        ]

        if answers.isComplete {
            if let completedAt = answers.completedAt {
                data["completedAt"] = Timestamp(date: completedAt)
            } else {
                data["completedAt"] = FieldValue.serverTimestamp()
            }
        }

        if let favoriteCuisine = answers.favoriteCuisine {
            data["favoriteCuisine"] = favoriteCuisine
        }

        if let cookingLevel = answers.cookingLevel {
            data["cookingLevel"] = cookingLevel
        }

        if let kitchenStyle = answers.kitchenStyle {
            data["kitchenStyle"] = kitchenStyle
        }

        try await database
            .collection("onboardingAnswers")
            .document(userID)
            .setData(data, merge: true)
        #endif
    }
}
