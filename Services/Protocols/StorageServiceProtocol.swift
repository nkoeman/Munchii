import Foundation

protocol StorageServiceProtocol: AnyObject {
    func placeholderImageIdentifiers() -> [String]
    func uploadImages(_ imageData: [Data], userID: User.ID, postID: RecipePost.ID) async throws -> [String]
    func deleteImages(at urlStrings: [String]) async throws
}
