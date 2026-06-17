import SwiftUI

struct CookModeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: CookModeViewModel
    @State private var isShowingCompletion = false
    @State private var isShowingCookedResult = false

    init(viewModel: CookModeViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppSpacing.xl) {
                    AppSectionHeader(
                        title: viewModel.post.recipeTitle,
                        caption: strings.cookModeCaption
                    )

                    servingsCard

                    if !viewModel.scaledIngredients.isEmpty {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            AppSectionHeader(title: strings.recipeIngredientsTitle, caption: nil)

                            AppCard(padding: AppSpacing.md) {
                                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                                    ForEach(viewModel.scaledIngredients) { ingredient in
                                        Text("• \(ingredient.text)")
                                            .appText(AppTypography.body)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                }
                            }
                        }
                    }

                    if let currentStep = viewModel.currentStep {
                        AppCard(padding: AppSpacing.lg) {
                            VStack(alignment: .leading, spacing: AppSpacing.md) {
                                Text(strings.createStepTitle(currentStep.order))
                                    .appText(AppTypography.sectionTitle)

                                Text(currentStep.instruction)
                                    .appText(AppTypography.body)
                                    .fixedSize(horizontal: false, vertical: true)

                                if let duration = currentStep.durationMinutes, duration > 0 {
                                    MunchiiTag(
                                        title: strings.recipeDurationMinutes(duration),
                                        foreground: AppColors.textPrimary,
                                        background: AppColors.greenSoft
                                    )
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        HStack(spacing: AppSpacing.md) {
                            Button(strings.cookModePrevious) {
                                viewModel.previousStep()
                            }
                            .buttonStyle(AppSecondaryButtonStyle())
                            .disabled(!viewModel.canGoBack)

                            Button(viewModel.canGoForward ? strings.cookModeNext : strings.cookModeFinish) {
                                if viewModel.canGoForward {
                                    viewModel.nextStep()
                                } else {
                                    Task {
                                        let didMarkCooked = await viewModel.markCooked(userID: appState.currentUser?.id)
                                        if didMarkCooked || appState.isDemoSession {
                                            isShowingCompletion = true
                                        }
                                    }
                                }
                            }
                            .buttonStyle(AppPrimaryButtonStyle(isDisabled: false))
                        }
                    }

                    if let errorMessage = viewModel.errorMessage {
                        ValidationMessageView(message: errorMessage)
                    }
                }
                .padding(.horizontal, AppSpacing.pageHorizontal)
                .padding(.vertical, AppSpacing.pageVertical)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
        .sheet(isPresented: $isShowingCompletion) {
            CookCompletionView(
                recipeTitle: viewModel.post.recipeTitle,
                onShare: {
                    isShowingCompletion = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        isShowingCookedResult = true
                    }
                },
                onSkip: {
                    isShowingCompletion = false
                    dismiss()
                }
            )
            .environmentObject(appState)
            .environmentObject(services)
        }
        .sheet(isPresented: $isShowingCookedResult) {
            NavigationStack {
                CookedResultView(
                    originalRecipe: viewModel.post,
                    viewModel: CookedResultViewModel(
                        postService: activePostService,
                        storageService: activeStorageService,
                        cookbookService: activeCookbookService
                    ),
                    onPublished: {
                        isShowingCookedResult = false
                        dismiss()
                    }
                )
            }
            .environmentObject(appState)
            .environmentObject(services)
        }
    }

    private var servingsCard: some View {
        AppCard(padding: AppSpacing.md) {
            HStack(spacing: AppSpacing.md) {
                Button(action: viewModel.decrementServings) {
                    Image(systemName: "minus")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.cookModeDecreaseServings)

                Text(strings.recipeServes(viewModel.selectedServings))
                    .appText(AppTypography.bodyEmphasis)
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

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeStorageService: StorageServiceProtocol {
        appState.isDemoSession ? MockStorageService() : services.storageService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct CookModeView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            CookModeView(
                viewModel: CookModeViewModel(
                    post: FeedService.shared.feedPosts()[0]
                )
            )
        }
        .environmentObject(AppState.previewOnboarded)
        .environmentObject(AppServices.mock)
    }
}

