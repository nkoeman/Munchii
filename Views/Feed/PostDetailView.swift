import SwiftUI

struct PostDetailView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: PostDetailViewModel
    @State private var selectedOriginalPost: RecipePost?
    @State private var isShowingOriginalPost = false
    @State private var isShowingCookMode = false
    @State private var attributionErrorMessage: String?

    init(viewModel: PostDetailViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.xl) {
                    PostCardView(
                        post: viewModel.post,
                        language: appState.selectedLanguage,
                        showsViewRecipeButton: false,
                        onLike: viewModel.toggleLike,
                        onOpenOriginalRecipe: openOriginalRecipe,
                        onComment: {}
                    )

                    recipeDetailsSection
                    commentsSection
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.top, AppSpacing.lg)
                .padding(.bottom, 96)
            }
        }
        .navigationTitle(strings.recipeTitle)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $isShowingOriginalPost) {
            if let selectedOriginalPost {
                PostDetailView(
                    viewModel: PostDetailViewModel(
                        post: selectedOriginalPost,
                        currentUser: appState.currentUser,
                        postService: activePostService,
                        cookbookService: activeCookbookService
                    )
                )
            }
        }
        .navigationDestination(isPresented: $isShowingCookMode) {
            CookModeView(
                viewModel: CookModeViewModel(
                    post: viewModel.post,
                    cookbookService: activeCookbookService
                )
            )
            .environmentObject(appState)
            .environmentObject(services)
        }
        .toolbar {
            if shouldShowSaveButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: viewModel.toggleSaved) {
                        Image(systemName: viewModel.post.isSavedByCurrentUser ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(width: 44, height: 44)
                    }
                    .disabled(viewModel.isUpdatingSavedState)
                    .accessibilityLabel(viewModel.post.isSavedByCurrentUser ? strings.removeSavedRecipe : strings.saveRecipe)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            CommentInputView(
                text: $viewModel.draftComment,
                isSubmitting: viewModel.isSubmittingComment,
                maxLength: viewModel.commentLimit,
                language: appState.selectedLanguage
            ) {
                Task {
                    await viewModel.submitComment()
                }
            }
        }
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
            await viewModel.loadSavedState()
            await viewModel.loadComments()
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
    }

    private var commentsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            AppSectionHeader(
                title: strings.notesTitle,
                caption: strings.notesCaption
            )

            if let errorMessage = attributionErrorMessage ?? viewModel.errorMessage {
                ValidationMessageView(message: errorMessage)
            }

            if let statusMessage = viewModel.statusMessage {
                ValidationMessageView(message: statusMessage, isSuccess: true)
            }

            if viewModel.isLoadingComments {
                commentsLoadingState
            } else if viewModel.comments.isEmpty {
                commentsEmptyState
            } else {
                AppCard(padding: AppSpacing.md) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(viewModel.comments) { comment in
                            CommentRowView(comment: comment)

                            if comment.id != viewModel.comments.last?.id {
                                Divider()
                                    .background(AppColors.divider)
                            }
                        }
                    }
                }
            }
        }
    }

    private var commentsLoadingState: some View {
        AppCard {
            HStack(spacing: AppSpacing.sm) {
                ProgressView()
                    .tint(AppColors.primary)

                Text(strings.notesLoading)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

                Spacer(minLength: 0)
            }
        }
    }

    private var commentsEmptyState: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Image(systemName: "text.bubble")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(AppColors.primary)

                Text(strings.notesEmptyTitle)
                    .appText(AppTypography.bodyEmphasis)

                Text(strings.notesEmptyMessage)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var recipeDetailsSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            if let servings = viewModel.post.servings, servings > 0 {
                servingsSelectorCard(originalServings: servings)
            }

            if !viewModel.scaledIngredientLines.isEmpty {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    AppSectionHeader(
                        title: strings.recipeIngredientsTitle,
                        caption: nil
                    )

                    AppCard(padding: AppSpacing.md) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            ForEach(viewModel.scaledIngredientLines) { ingredient in
                                Text("• \(ingredient.text)")
                                    .appText(AppTypography.body)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }
            }

            if !viewModel.post.recipeSteps.isEmpty {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    AppSectionHeader(
                        title: strings.recipeStepsTitle,
                        caption: nil
                    )

                    AppCard(padding: AppSpacing.md) {
                        VStack(alignment: .leading, spacing: AppSpacing.lg) {
                            ForEach(viewModel.post.recipeSteps) { step in
                                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                                    HStack(alignment: .firstTextBaseline, spacing: AppSpacing.sm) {
                                        Text("\(step.order).")
                                            .appText(AppTypography.bodyEmphasis)

                                        Text(step.instruction)
                                            .appText(AppTypography.body)

                                        Spacer(minLength: 0)
                                    }

                                    if let duration = step.durationMinutes, duration > 0 {
                                        Text(strings.recipeDurationMinutes(duration))
                                            .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                                            .padding(.leading, 22)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            if !viewModel.post.recipeSteps.isEmpty {
                Button(strings.cookModeStart) {
                    isShowingCookMode = true
                }
                .buttonStyle(AppPrimaryButtonStyle())
            }
        }
    }

    private func servingsSelectorCard(originalServings: Int) -> some View {
        AppCard(padding: AppSpacing.md) {
            HStack(spacing: AppSpacing.md) {
                Button(action: viewModel.decrementServings) {
                    Image(systemName: "minus")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.cookModeDecreaseServings)

                VStack(spacing: 2) {
                    Text(strings.recipeServes(viewModel.selectedServings))
                        .appText(AppTypography.bodyEmphasis)

                    if viewModel.selectedServings != originalServings {
                        Text(strings.recipeServesOriginal(originalServings))
                            .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    }
                }
                .frame(maxWidth: .infinity)

                Button(action: viewModel.incrementServings) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.cookModeIncreaseServings)
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var shouldShowSaveButton: Bool {
        !viewModel.post.isOwned(by: appState.currentUser?.id)
    }

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }

    private func openOriginalRecipe() {
        Task {
            let originalPost = await viewModel.fetchOriginalRecipe()
            await MainActor.run {
                if let originalPost {
                    attributionErrorMessage = nil
                    selectedOriginalPost = originalPost
                    isShowingOriginalPost = true
                } else {
                    attributionErrorMessage = strings.cookedFromOpenError
                }
            }
        }
    }
}

struct PostDetailView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                PostDetailView(viewModel: .previewWithComments)
            }
            .environmentObject(AppState.previewOnboarded)
            .environmentObject(AppServices.mock)
            .previewDisplayName("With Comments")

            NavigationStack {
                PostDetailView(viewModel: .previewEmpty)
            }
            .environmentObject(AppState.previewOnboarded)
            .environmentObject(AppServices.mock)
            .previewDisplayName("Empty")
        }
    }
}
