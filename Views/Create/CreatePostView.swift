import SwiftUI

struct CreatePostView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: CreatePostViewModel
    @FocusState private var focusedField: CreateField?

    init(viewModel: CreatePostViewModel = CreatePostViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: AppSpacing.xl) {
                    headerBar
                    if let importedDraftMessage = viewModel.importedDraftMessage {
                        importedDraftBanner(importedDraftMessage)
                    }
                    titleSection
                    imageSection
                    servingsSection
                    ingredientsSection
                    stepsSection
                    publishSection
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.lg)
                .contentShape(Rectangle())
                .onTapGesture {
                    dismissKeyboard()
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.updateLanguage(appState.selectedLanguage)
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
    }

    private var headerBar: some View {
        HStack(spacing: AppSpacing.md) {
            Spacer(minLength: 0)

            HStack(spacing: 12) {
                NavigationLink {
                    NotificationsView(
                        viewModel: NotificationsViewModel(
                            notificationService: activeNotificationService
                        )
                    )
                    .environmentObject(appState)
                } label: {
                    ZStack(alignment: .topTrailing) {
                        MainHeaderButton(symbol: "bell")

                        if appState.unreadNotificationCount > 0 {
                            Circle()
                                .fill(AppColors.accentRed)
                                .frame(width: 8, height: 8)
                                .offset(x: 3, y: -3)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.exploreNotificationsLabel)
                .accessibilityValue(appState.unreadNotificationCount > 0 ? strings.unreadNotifications(appState.unreadNotificationCount) : strings.noUnreadNotifications)

                NavigationLink {
                    profileDestination
                } label: {
                    MainHeaderProfileButton(user: appState.currentUser)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.genericProfile)
            }
        }
    }

    private var titleSection: some View {
        FormSectionCard(
            title: strings.createTitle,
            caption: strings.createTitleCaption
        ) {
            TextField(strings.createTitlePlaceholder, text: $viewModel.recipeTitle)
                .font(AppTypography.title)
                .foregroundStyle(AppColors.textPrimary)
                .padding(.horizontal, AppSpacing.md)
                .frame(minHeight: 62)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }
                .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
                .focused($focusedField, equals: .title)
                .submitLabel(.done)
                .onSubmit {
                    dismissKeyboard()
                }
        }
    }

    private var imageSection: some View {
        FormSectionCard(
            title: strings.createPhotosTitle,
            caption: strings.createPhotosCaption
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
    }

    private var ingredientsSection: some View {
        FormSectionCard(
            title: strings.createIngredientsTitle,
            caption: strings.createIngredientsCaption
        ) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ingredientRows

                Button {
                    viewModel.addIngredientLine()
                } label: {
                    Label(strings.createAddIngredient, systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }
        }
    }

    private var servingsSection: some View {
        FormSectionCard(
            title: strings.createServingsTitle,
            caption: strings.createServingsCaption
        ) {
            TextField(strings.createServingsPlaceholder, text: $viewModel.servingsText)
                .textFieldStyle(AppTextFieldStyle())
                .keyboardType(.numberPad)
        }
    }

    private var ingredientRows: some View {
        List {
            ForEach(viewModel.ingredientDrafts) { ingredient in
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    HStack(spacing: AppSpacing.sm) {
                        TextField(
                            strings.createIngredientLinePlaceholder,
                            text: Binding(
                                get: { ingredient.text },
                                set: { viewModel.updateIngredientText($0, for: ingredient.id) }
                            )
                        )
                        .textFieldStyle(.plain)
                        .font(AppTypography.body)
                        .foregroundStyle(AppColors.textPrimary)
                        .focused($focusedField, equals: .ingredient(ingredient.id))

                        Button {
                            viewModel.removeIngredientLine(ingredient.id)
                        } label: {
                            Image(systemName: "minus.circle")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(AppColors.textSecondary)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(strings.createRemoveIngredient)
                    }

                    if ingredient.needsReview {
                        HStack(spacing: AppSpacing.xs) {
                            Image(systemName: "exclamationmark.circle")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppColors.textSecondary)

                            Text(strings.importNeedsReview)
                                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                        }
                        .accessibilityLabel(strings.importNeedsReview)
                    }
                }
                .padding(.vertical, 4)
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 8))
                .listRowBackground(Color.white)
            }
            .onMove(perform: viewModel.moveIngredients)
        }
        .environment(\.editMode, .constant(.active))
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .frame(minHeight: 96, idealHeight: ingredientListIdealHeight, maxHeight: ingredientListIdealHeight)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                .stroke(AppColors.divider, lineWidth: 1)
        }
    }

    private var stepsSection: some View {
        FormSectionCard(
            title: strings.createStepsTitle,
            caption: strings.createStepsCaption
        ) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ForEach(viewModel.stepDrafts) { step in
                    AppCard(padding: AppSpacing.md) {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            HStack(alignment: .center, spacing: AppSpacing.sm) {
                                Text(strings.createStepTitle(step.order))
                                    .appText(AppTypography.bodyEmphasis)

                                Spacer()

                                if viewModel.stepDrafts.count > 1 {
                                    Button {
                                        viewModel.removeStep(step.id)
                                    } label: {
                                        Image(systemName: "minus.circle")
                                            .font(.system(size: 16, weight: .medium))
                                            .frame(width: 44, height: 44)
                                    }
                                    .buttonStyle(.plain)
                                    .foregroundStyle(AppColors.textSecondary)
                                    .accessibilityLabel(strings.createRemoveStep)
                                }
                            }

                            TextEditorPlaceholder(
                                text: Binding(
                                    get: { step.instruction },
                                    set: { viewModel.updateStepInstruction($0, for: step.id) }
                                ),
                                placeholder: step.order == 1 ? strings.createStepsPlaceholder : strings.createStepInstructionPlaceholder,
                                minHeight: 120
                            )

                            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                                Text(strings.createStepDurationLabel)
                                    .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                                HStack(spacing: AppSpacing.sm) {
                                    TextField(
                                        strings.createStepDurationPlaceholder,
                                        text: Binding(
                                            get: { step.durationText },
                                            set: { viewModel.updateStepDuration($0, for: step.id) }
                                        )
                                    )
                                    .textFieldStyle(AppTextFieldStyle())
                                    .keyboardType(.numberPad)

                                    Text(strings.createMinutes)
                                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                                        .frame(minWidth: 60, alignment: .leading)
                                }
                            }
                        }
                    }
                }

                Button {
                    viewModel.addStep()
                } label: {
                    Label(strings.createAddStep, systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }
        }
    }

    private var publishSection: some View {
        VStack(spacing: AppSpacing.sm) {
            Button {
                dismissKeyboard()
                Task {
                    _ = await viewModel.publish(author: appState.currentUser ?? MockDataService.shared.currentUser())
                }
            } label: {
                if viewModel.isPublishing {
                    ProgressView()
                        .tint(AppColors.background)
                } else {
                    Text(strings.publishRecipe)
                }
            }
            .buttonStyle(AppPrimaryButtonStyle(isDisabled: !viewModel.canPublish || viewModel.isPublishing))
            .disabled(!viewModel.canPublish || viewModel.isPublishing)

            if let validationMessage = viewModel.validationMessage {
                ValidationMessageView(message: validationMessage)
                    .transition(.opacity)
            } else if let successMessage = viewModel.successMessage {
                ValidationMessageView(message: successMessage, isSuccess: true)
                    .transition(.opacity)
            } else if let statusMessage = viewModel.publishStatusMessage {
                Text(statusMessage)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    .multilineTextAlignment(.center)
            } else if !viewModel.canPublish {
                Text(strings.createPublishHint)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    .multilineTextAlignment(.center)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: viewModel.validationMessage)
        .animation(.easeInOut(duration: 0.18), value: viewModel.successMessage)
    }

    private func dismissKeyboard() {
        focusedField = nil
    }

    private func importedDraftBanner(_ message: String) -> some View {
        AppCard(padding: AppSpacing.md) {
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(AppColors.primary)
                    .frame(width: 20, height: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(strings.importedRecipeLabel)
                        .appText(AppTypography.captionEmphasis, color: AppColors.textPrimary, lineSpacing: 1)

                    Text(message)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var ingredientListIdealHeight: CGFloat {
        let visibleRows = max(viewModel.ingredientDrafts.count, 1)
        return CGFloat(visibleRows) * 88 + 20
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var profileDestination: some View {
        ProfileView(
            viewModel: ProfileViewModel(
                postService: activePostService,
                cookbookService: activeCookbookService,
                storageService: activeStorageService,
                userService: activeUserService,
                currentUser: appState.currentUser,
                currentUserID: appState.currentUser?.id
            )
        )
        .environmentObject(appState)
    }

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeNotificationService: NotificationServiceProtocol {
        appState.isDemoSession ? MockNotificationService.shared : services.notificationService
    }

    private var activeStorageService: StorageServiceProtocol {
        appState.isDemoSession ? MockStorageService() : services.storageService
    }

    private var activeUserService: UserServiceProtocol {
        appState.isDemoSession ? MockUserService() : services.userService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }
}

private extension CreatePostView {
    enum CreateField: Hashable {
        case title
        case ingredient(UUID)
    }
}

struct CreatePostView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                CreatePostView()
            }
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Empty")

            NavigationStack {
                CreatePostView(viewModel: previewFilledViewModel)
            }
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Partially Filled")

            NavigationStack {
                CreatePostView(viewModel: previewImportedViewModel)
            }
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Imported Draft")
        }
    }

    private static var previewFilledViewModel: CreatePostViewModel {
        let viewModel = CreatePostViewModel()
        viewModel.fillPreviewData()
        return viewModel
    }

    private static var previewImportedViewModel: CreatePostViewModel {
        let viewModel = CreatePostViewModel()
        viewModel.applyImportedRecipeDraft(
            ImportedRecipeDraft(
                title: "Roasted tomatoes",
                servings: 4,
                ingredients: [
                    ImportedIngredientDraft(name: "Tomatoes", quantity: "8", unit: nil),
                    ImportedIngredientDraft(name: "Olive oil", quantity: "2", unit: "tbsp"),
                    ImportedIngredientDraft(name: "Garden herb mix", quantity: nil, unit: nil)
                ],
                steps: [
                    ImportedStepDraft(order: 1, instruction: "Heat the oven.", durationMinutes: 10),
                    ImportedStepDraft(order: 2, instruction: "Roast until the edges soften.", durationMinutes: 30)
                ]
            )
        )
        return viewModel
    }
}
