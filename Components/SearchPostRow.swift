import SwiftUI

struct SearchPostRow: View {
    @EnvironmentObject private var appState: AppState
    let post: RecipePost

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            thumbnail

            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(post.recipeTitle)
                    .appText(AppTypography.bodyEmphasis)
                    .lineLimit(2)

                Text(post.author.displayName)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

                Text(post.ingredients.prefix(3).map { $0.localizedName(for: appState.selectedLanguage) }.joined(separator: ", "))
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, AppSpacing.xs)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let urlString = post.imageURLs.first, let url = URL(string: urlString) {
            AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.2))) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                        .fill(AppColors.elevatedSurface)
                        .overlay {
                            Image(systemName: "photo")
                                .foregroundStyle(AppColors.primary)
                        }
                }
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
        } else {
            ImagePlaceholderView(theme: RecipeImageTheme.placeholder(for: post.primaryImageIdentifier), height: 72)
                .frame(width: 72, height: 72)
        }
    }
}

struct SearchPostRow_Previews: PreviewProvider {
    static var previews: some View {
        SearchPostRow(post: FeedService.shared.feedPosts()[0])
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
