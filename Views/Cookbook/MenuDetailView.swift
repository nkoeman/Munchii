import SwiftUI

struct MenuDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: MenuDetailViewModel
    @State private var selectedPost: RecipePost?
    @State private var isShowingRenameSheet = false
    @State private var isShowingDeleteConfirmation = false
    @State private var isShowingPostDetail = false
    @State private var menuNameDraft = ""

    init(viewModel: MenuDetailViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.xl) {
                    if let errorMessage = viewModel.errorMessage, !viewModel.isLoading {
                        ValidationMessageView(message: errorMessage)
                    }

                    if let statusMessage = viewModel.statusMessage, !viewModel.isLoading {
                        ValidationMessageView(message: statusMessage, isSuccess: true)
                    }

                    header

                    if viewModel.isLoading {
                        ForEach(0..<2, id: \.self) { _ in
                            FeedLoadingCardView()
                        }
                    } else if viewModel.recipes.isEmpty {
                        EmptyStateView(
                            systemImage: "book.closed",
                            title: strings.menuNoRecipesTitle,
                            message: strings.menuNoRecipesMessage
                        )
                    } else {
                        ForEach(viewModel.recipes) { post in
                            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                Button {
                                    selectedPost = post
                                    isShowingPostDetail = true
                                } label: {
                                    CookbookRecipeCardView(post: post)
                                }
                                .buttonStyle(.plain)

                                HStack {
                                    Spacer()

                                    Button(strings.removeFromMenu) {
                                        Task {
                                            await viewModel.removeRecipe(post, userID: appState.currentUser?.id)
                                        }
                                    }
                                    .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)
                                    .frame(minHeight: 44)
                                }
                                .padding(.horizontal, AppSpacing.sm)
                            }
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.pageHorizontal)
                .padding(.vertical, AppSpacing.pageVertical)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(viewModel.menu.name)
                    .appText(AppTypography.sectionTitle)
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(strings.renameMenu) {
                        menuNameDraft = viewModel.menu.name
                        viewModel.clearTransientMessages()
                        isShowingRenameSheet = true
                    }

                    Button(strings.deleteMenu, role: .destructive) {
                        isShowingDeleteConfirmation = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(AppColors.textPrimary)
                        .frame(width: 44, height: 44)
                }
            }
        }
        .navigationDestination(isPresented: $isShowingPostDetail) {
            if let selectedPost {
                PostDetailView(
                    viewModel: viewModel.makePostDetailViewModel(
                        for: selectedPost,
                        currentUser: appState.currentUser
                    )
                )
            }
        }
        .sheet(isPresented: $isShowingRenameSheet) {
            MenuEditorSheet(
                title: strings.renameMenu,
                actionTitle: strings.genericSave,
                name: $menuNameDraft,
                errorMessage: viewModel.errorMessage
            ) {
                Task {
                    let didRename = await viewModel.renameMenu(
                        to: menuNameDraft,
                        userID: appState.currentUser?.id
                    )

                    if didRename {
                        isShowingRenameSheet = false
                    }
                }
            }
            .environmentObject(appState)
        }
        .confirmationDialog(
            strings.menuDeleteTitle,
            isPresented: $isShowingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(strings.genericCancel, role: .cancel) {}
            Button(strings.genericDelete, role: .destructive) {
                Task {
                    await viewModel.deleteMenu(userID: appState.currentUser?.id)
                }
            }
        } message: {
            Text(strings.menuDeleteMessage)
        }
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
            await viewModel.loadRecipes(for: appState.currentUser?.id)
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
        .onChange(of: viewModel.isDeleted) { isDeleted in
            if isDeleted {
                dismiss()
            }
        }
    }

    private var header: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text(viewModel.menu.name)
                    .appText(AppTypography.sectionTitle)

                Text(strings.menuRecipeCount(viewModel.menu.recipeCount))
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct MenuDetailView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                MenuDetailView(viewModel: .previewLoaded)
            }
            .previewDisplayName("Loaded")

            NavigationStack {
                MenuDetailView(viewModel: .previewEmpty)
            }
            .previewDisplayName("Empty")
        }
        .environmentObject(AppState.previewOnboarded)
    }
}
