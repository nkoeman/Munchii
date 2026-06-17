import SwiftUI

struct ExplorePostGridItem: View {
    let post: RecipePost
    var isLarge = false

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            image

            VStack(alignment: .leading, spacing: 2) {
                Text(post.recipeTitle)
                    .appText(AppTypography.captionEmphasis)
                    .lineLimit(2)

                Text(post.author.displayName)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    .lineLimit(1)
            }
            .padding(.horizontal, AppSpacing.xxs)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(post.recipeTitle) by \(post.author.displayName)")
    }

    @ViewBuilder
    private var image: some View {
        if let urlString = post.imageURLs.first, let url = URL(string: urlString) {
            AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.2))) { phase in
                switch phase {
                case .empty:
                    imageLoadingState
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: imageHeight)
                        .clipped()
                case .failure:
                    imageFallbackState
                @unknown default:
                    imageLoadingState
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: imageHeight)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
        } else {
            ImagePlaceholderView(theme: RecipeImageTheme.placeholder(for: post.primaryImageIdentifier), height: imageHeight)
        }
    }

    private var imageLoadingState: some View {
        RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
            .fill(AppColors.elevatedSurface)
            .overlay {
                ProgressView()
                    .tint(AppColors.primary)
            }
    }

    private var imageFallbackState: some View {
        RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
            .fill(AppColors.elevatedSurface)
            .overlay {
                Image(systemName: "photo")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(AppColors.primary)
            }
    }

    private var imageHeight: CGFloat {
        isLarge ? 260 : 188
    }
}

struct ExplorePostGridItem_Previews: PreviewProvider {
    static var previews: some View {
        ExplorePostGridItem(post: FeedService.shared.feedPosts()[0])
            .padding()
            .background(AppColors.background)
    }
}
