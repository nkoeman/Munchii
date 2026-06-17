import Foundation

final class MockStorageService: StorageServiceProtocol {
    func placeholderImageIdentifiers() -> [String] {
        RecipeImageTheme.allCases.map(\.rawValue)
    }

    func uploadImages(_ imageData: [Data], userID: User.ID, postID: RecipePost.ID) async throws -> [String] {
        []
    }

    func deleteImages(at urlStrings: [String]) async throws {
    }
}
