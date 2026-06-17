import SwiftUI

struct CookedResultView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: CookedResultViewModel
    let originalRecipe: RecipePost
    let onPublished: () -> Void

    init(
        originalRecipe: RecipePost,
        viewModel: CookedResultViewModel,
        onPublished: @escaping () -> Void = {}
    ) {
        self.originalRecipe = originalRecipe
        self.onPublished = onPublished
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: AppSpacing.xl) {
                    AppCard(padding: AppSpacing.lg) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text(strings.cookedFromLabel)
                                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

                            Text(originalRecipe.recipeTitle)
                                .appText(AppTypography.sectionTitle)

                            Text(strings.cookedFromByline(originalRecipe.author.displayUsername))
                                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    FormSectionCard(
                        title: strings.cookedResultPhotosTitle,
                        caption: strings.cookedResultPhotosCaption
                    ) {
                        PhotoAttachmentPickerView(
                            selectedImages: viewModel.selectedImages,
                            remainingSlots: viewModel.remainingImageSlots,
                            maxSelection: 5,
                            language: appState.selectedLanguage,
                            onAddImageData: viewModel.addImageData,
                            onRemove: viewModel.removeImage,
                            onMessage: viewModel.presentPhotoMessage
                        )
                    }

                    FormSectionCard(
                        title: strings.cookedResultCaptionTitle,
                        caption: strings.cookedResultCaptionCaption
                    ) {
                        TextEditorPlaceholder(
                            text: $viewModel.caption,
                            placeholder: strings.cookedResultCaptionPlaceholder,
                            minHeight: 140
                        )
                    }

                    VStack(spacing: AppSpacing.sm) {
                        Button {
                            Task {
                                let didPublish = await viewModel.publish(
                                    author: appState.currentUser ?? MockDataService.shared.currentUser(),
                                    originalRecipe: originalRecipe
                                )

                                if didPublish {
                                    dismiss()
                                    onPublished()
                                }
                            }
                        } label: {
                            if viewModel.isPublishing {
                                ProgressView()
                                    .tint(AppColors.background)
                            } else {
                                Text(strings.cookedResultPublish)
                            }
                        }
                        .buttonStyle(AppPrimaryButtonStyle(isDisabled: !viewModel.canPublish))
                        .disabled(!viewModel.canPublish)

                        if let validationMessage = viewModel.validationMessage {
                            ValidationMessageView(message: validationMessage)
                        }
                    }
                }
                .padding(.horizontal, AppSpacing.pageHorizontal)
                .padding(.vertical, AppSpacing.pageVertical)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(strings.genericCancel) {
                    dismiss()
                }
            }
        }
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct CookedResultView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            CookedResultView(
                originalRecipe: FeedService.shared.feedPosts()[0],
                viewModel: CookedResultViewModel()
            )
        }
        .environmentObject(AppState.previewOnboarded)
        .environmentObject(AppServices.mock)
    }
}
