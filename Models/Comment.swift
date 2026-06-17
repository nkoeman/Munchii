import Foundation

struct Comment: Identifiable, Equatable, Codable {
    let id: String
    let postID: RecipePost.ID
    let userID: User.ID
    let userDisplayName: String
    let text: String
    let createdAt: Date

    init(
        id: String = UUID().uuidString,
        postID: RecipePost.ID,
        userID: User.ID,
        userDisplayName: String,
        text: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.postID = postID
        self.userID = userID
        self.userDisplayName = userDisplayName
        self.text = text
        self.createdAt = createdAt
    }
}
