import SwiftUI

enum AppRecipeCardLayout {
    static let imageHeight: CGFloat = 150
    static let cardCornerRadius: CGFloat = 14
    static let gridSpacing: CGFloat = 12
    static let textSpacing: CGFloat = 3
    static let horizontalPadding: CGFloat = 10
    static let topPadding: CGFloat = 8
    static let bottomPadding: CGFloat = 10
}

struct CookbookRecipeCardView: View {
    let post: RecipePost

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            image

            VStack(alignment: .leading, spacing: AppRecipeCardLayout.textSpacing) {
                Text(post.recipeTitle)
                    .appText(AppTypography.captionEmphasis)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(post.author.displayUsername)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, AppRecipeCardLayout.horizontalPadding)
            .padding(.top, AppRecipeCardLayout.topPadding)
            .padding(.bottom, AppRecipeCardLayout.bottomPadding)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: AppRecipeCardLayout.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRecipeCardLayout.cardCornerRadius, style: .continuous)
                .stroke(AppColors.divider, lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: AppRecipeCardLayout.cardCornerRadius, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(post.recipeTitle) by \(post.author.displayName)")
    }

    @ViewBuilder
    private var image: some View {
        #if os(iOS)
        if let imageURL = post.imageURLs.first {
            RemoteRecipeImageView(urlString: imageURL, height: AppRecipeCardLayout.imageHeight)
                .aspectRatio(1, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipped()
        } else if let identifier = post.images.first {
            ImagePlaceholderView(theme: RecipeImageTheme.placeholder(for: identifier), height: AppRecipeCardLayout.imageHeight)
                .aspectRatio(1, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipped()
        }
        #else
        if let imageURL = post.imageURLs.first {
            RemoteRecipeImageView(urlString: imageURL, height: AppRecipeCardLayout.imageHeight)
                .aspectRatio(1, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipped()
        } else if let identifier = post.images.first {
            ImagePlaceholderView(theme: RecipeImageTheme.placeholder(for: identifier), height: AppRecipeCardLayout.imageHeight)
                .aspectRatio(1, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipped()
        }
        #endif
    }
}

struct CookbookRecipeCardView_Previews: PreviewProvider {
    static var previews: some View {
        CookbookRecipeCardView(
            post: FeedService.shared.feedPosts()[0]
        )
        .padding()
        .background(AppColors.background)
    }
}
