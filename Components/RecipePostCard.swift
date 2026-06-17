import SwiftUI

struct RecipePostCard: View {
    let post: RecipePost
    var onLike: () -> Void = {}

    var body: some View {
        PostCardView(post: post, onLike: onLike)
    }
}

struct RecipePostCard_Previews: PreviewProvider {
    static var previews: some View {
        RecipePostCard(post: FeedService.shared.feedPosts()[0])
            .padding()
            .background(AppColors.background)
    }
}
