import SwiftUI

struct PostCardView: View {
    @EnvironmentObject private var appState: AppState
    let post: RecipePost
    var language: AppLanguage = .english
    var showMenu: Bool = false
    var showsViewRecipeButton: Bool = true
    var onDelete: (() -> Void)?
    var onLike: () -> Void = {}
    var onSave: (() -> Void)?
    var onOpenOriginalRecipe: (() -> Void)?
    var onComment: () -> Void = {}

    var body: some View {
        AppCard(padding: AppSpacing.sm) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                header

                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    if post.isCookedResult {
                        MunchiiTag(
                            title: strings.cookedBadge,
                            foreground: AppColors.textPrimary,
                            background: AppColors.greenSoft
                        )
                    }

                    Text(post.recipeTitle)
                        .appText(AppTypography.cardTitle)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, AppSpacing.xs)

                if post.hasOriginalRecipeAttribution {
                    attributionBlock
                        .padding(.horizontal, AppSpacing.xs)
                }

                imageCarousel

                footer
                .padding(.horizontal, AppSpacing.xs)
                .padding(.bottom, AppSpacing.xs)
            }
        }
    }

    private var header: some View {
        HStack(spacing: AppSpacing.sm) {
            AvatarView(initials: post.author.avatarInitials, size: 42, showsRing: true)

            VStack(alignment: .leading, spacing: 2) {
                Text(post.author.displayName)
                    .appText(AppTypography.captionEmphasis)

                Text("\(post.author.displayUsername) • \(relativeTimestamp)")
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
            }

            Spacer()

            if showMenu {
                if let onDelete {
                    Menu {
                        Button(role: .destructive, action: onDelete) {
                            Label(strings.profileDeleteMenu, systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(strings.postOptions)
                } else {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, AppSpacing.xs)
        .padding(.top, AppSpacing.xs)
    }

    @ViewBuilder
    private var imageCarousel: some View {
        #if os(iOS)
        Group {
            TabView {
                if post.imageURLs.isEmpty {
                    ForEach(post.images, id: \.self) { identifier in
                        ImagePlaceholderView(
                            theme: RecipeImageTheme.placeholder(for: identifier),
                            height: 292
                        )
                        .padding(.horizontal, 1)
                    }
                } else {
                    ForEach(post.imageURLs, id: \.self) { urlString in
                        RemoteRecipeImageView(urlString: urlString, height: 292)
                            .padding(.horizontal, 1)
                    }
                }
            }
        }
        .frame(height: 292)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
        .tabViewStyle(.page(indexDisplayMode: imageCount > 1 ? .automatic : .never))
        .indexViewStyle(.page(backgroundDisplayMode: .never))
        .accessibilityLabel("\(post.recipeTitle) image carousel")
        #else
        Group {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    if post.imageURLs.isEmpty {
                        ForEach(post.images, id: \.self) { identifier in
                            ImagePlaceholderView(
                                theme: RecipeImageTheme.placeholder(for: identifier),
                                height: 292
                            )
                            .frame(width: 292)
                        }
                    } else {
                        ForEach(post.imageURLs, id: \.self) { urlString in
                            RemoteRecipeImageView(urlString: urlString, height: 292)
                                .frame(width: 292)
                        }
                    }
                }
            }
        }
        .frame(height: 292)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
        .accessibilityLabel("\(post.recipeTitle) image carousel")
        #endif
    }

    private var imageCount: Int {
        post.imageURLs.isEmpty ? post.images.count : post.imageURLs.count
    }

    @ViewBuilder
    private var attributionBlock: some View {
        let content = VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(strings.cookedFromLabel)
                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

            if let originalRecipeTitle = post.originalRecipeTitle {
                Text(originalRecipeTitle)
                    .appText(AppTypography.captionEmphasis)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let username = post.originalRecipeDisplayUsername {
                Text(strings.cookedFromByline(username))
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, AppSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                .fill(AppColors.elevatedSurface)
        )

        if let onOpenOriginalRecipe {
            Button(action: onOpenOriginalRecipe) {
                content
            }
            .buttonStyle(.plain)
            .accessibilityLabel(strings.postViewRecipeDetails)
        } else {
            content
        }
    }

    private var footer: some View {
        HStack(spacing: AppSpacing.md) {
            Button(action: onLike) {
                Label("\(post.likeCount)", systemImage: post.isLikedByCurrentUser ? "heart.fill" : "heart")
                    .labelStyle(.titleAndIcon)
            }
            .font(AppTypography.captionEmphasis)
            .foregroundStyle(post.isLikedByCurrentUser ? AppColors.accentRed : AppColors.textSecondary)
            .frame(minHeight: 44)
            .scaleEffect(post.isLikedByCurrentUser ? 1.04 : 1)
            .animation(.easeInOut(duration: 0.16), value: post.isLikedByCurrentUser)
            .accessibilityLabel(post.isLikedByCurrentUser ? strings.postUnlikeRecipe : strings.postLikeRecipe)
            .accessibilityValue("\(post.likeCount) likes")

            Button(action: onComment) {
                Label("\(post.commentCount)", systemImage: "bubble")
                    .labelStyle(.titleAndIcon)
            }
            .font(AppTypography.captionEmphasis)
            .foregroundStyle(AppColors.textSecondary)
            .frame(minHeight: 44)
            .accessibilityLabel(strings.postViewComments)
            .accessibilityValue("\(post.commentCount) comments")

            if shouldShowSaveButton, let onSave {
                Button(action: onSave) {
                    Image(systemName: post.isSavedByCurrentUser ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 44, height: 44)
                }
                .foregroundStyle(AppColors.textSecondary)
                .accessibilityLabel(post.isSavedByCurrentUser ? strings.removeSavedRecipe : strings.saveRecipe)
            }

            Spacer(minLength: 0)

            if showsViewRecipeButton {
                Button(action: onComment) {
                    Text(strings.postViewRecipe)
                        .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)
                        .frame(minHeight: 44)
                }
                .accessibilityLabel(strings.postViewRecipeDetails)
            }
        }
    }

    private var relativeTimestamp: String {
        strings.relativeTimestamp(since: post.createdAt)
    }

    private var shouldShowSaveButton: Bool {
        !post.isOwned(by: appState.currentUser?.id)
    }

    private var strings: AppStrings {
        AppStrings(language: language)
    }
}

struct PostCardView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            PostCardView(post: FeedService.shared.feedPosts()[2])
                .previewDisplayName("Single Image")

            PostCardView(post: FeedService.shared.feedPosts()[5], showMenu: true)
                .previewDisplayName("Multi Image")

            PostCardView(post: likedPreviewPost)
                .previewDisplayName("Liked")

            PostCardView(post: savedPreviewPost, onSave: {})
                .previewDisplayName("Saved")

            PostCardView(post: cookedPreviewPost, onOpenOriginalRecipe: {})
                .previewDisplayName("Cooked Result")
        }
        .environmentObject(AppState.previewOnboarded)
        .padding()
        .background(AppColors.background)
    }

    private static var likedPreviewPost: RecipePost {
        var post = FeedService.shared.feedPosts()[0]
        post.isLikedByCurrentUser = true
        post.likeCount += 1
        return post
    }

    private static var savedPreviewPost: RecipePost {
        var post = FeedService.shared.feedPosts()[1]
        post.isSavedByCurrentUser = true
        return post
    }

    private static var cookedPreviewPost: RecipePost {
        FeedService.shared.feedPosts().first(where: { $0.isCookedResult }) ?? FeedService.shared.feedPosts()[0]
    }
}
