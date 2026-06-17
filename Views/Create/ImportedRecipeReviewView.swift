import SwiftUI

@MainActor
protocol ImportedRecipeDraftReviewing: ObservableObject {
    var importedDraft: ImportedRecipeDraft? { get set }
    func updateTitle(_ value: String)
    func updateServings(_ value: String)
    func addIngredient()
    func removeIngredient(_ ingredientID: UUID)
    func updateIngredientName(_ value: String, ingredientID: UUID)
    func updateIngredientQuantity(_ value: String, ingredientID: UUID)
    func updateIngredientUnit(_ value: String, ingredientID: UUID)
    func addStep()
    func removeStep(_ stepID: UUID)
    func updateStepInstruction(_ value: String, stepID: UUID)
    func updateStepDuration(_ value: String, stepID: UUID)
}

struct ImportedRecipeReviewView<ViewModel: ImportedRecipeDraftReviewing>: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @ObservedObject var viewModel: ViewModel
    let onUseRecipe: (ImportedRecipeDraft) -> Void
    let onCancel: () -> Void
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.lg) {
                        AppSectionHeader(
                            title: strings.importReviewTitle,
                            caption: strings.importReviewCaption
                        )

                        metadataCard

                        if !warnings.isEmpty {
                            warningsCard
                        }

                        if let validationMessage {
                            ValidationMessageView(message: validationMessage)
                        }

                        ingredientsCard
                        stepsCard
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
                        onCancel()
                    }
                    .foregroundStyle(AppColors.textSecondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(strings.importUseRecipe) {
                        let normalizedDraft = normalizedDraft
                        guard canUseDraft(normalizedDraft) else {
                            validationMessage = strings.importRecipeUseFailed
                            return
                        }

                        validationMessage = nil
                        dismiss()
                        onUseRecipe(normalizedDraft)
                    }
                    .foregroundStyle(AppColors.primary)
                }
            }
        }
    }

    private var metadataCard: some View {
        AppCard(padding: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(strings.createTitle)
                        .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                    TextField(
                        strings.createTitlePlaceholder,
                        text: Binding(
                            get: { draft.title },
                            set: viewModel.updateTitle
                        )
                    )
                    .textFieldStyle(AppTextFieldStyle())
                }

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(strings.createServingsTitle)
                        .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                    TextField(
                        strings.createServingsPlaceholder,
                        text: Binding(
                            get: { servingsText },
                            set: viewModel.updateServings
                        )
                    )
                    .keyboardType(.numberPad)
                    .textFieldStyle(AppTextFieldStyle())
                }
            }
        }
    }

    private var warningsCard: some View {
        AppCard(padding: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text(strings.importWarningsTitle)
                    .appText(AppTypography.bodyEmphasis)

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    ForEach(warnings, id: \.self) { warning in
                        HStack(alignment: .top, spacing: AppSpacing.xs) {
                            Circle()
                                .fill(AppColors.accentWarm)
                                .frame(width: 8, height: 8)
                                .padding(.top, 6)

                            Text(warning)
                                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
                        }
                    }
                }
            }
        }
    }

    private var ingredientsCard: some View {
        AppCard(padding: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text(strings.createIngredientsTitle)
                    .appText(AppTypography.bodyEmphasis)

                VStack(spacing: AppSpacing.sm) {
                    ForEach(draft.ingredients) { ingredient in
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            HStack(alignment: .top, spacing: AppSpacing.sm) {
                                TextField(
                                    strings.importIngredientQuantityPlaceholder,
                                    text: Binding(
                                        get: { ingredient.quantity ?? "" },
                                        set: { viewModel.updateIngredientQuantity($0, ingredientID: ingredient.id) }
                                    )
                                )
                                .keyboardType(.decimalPad)
                                .textFieldStyle(AppTextFieldStyle())
                                .frame(width: 86)

                                TextField(
                                    strings.importIngredientUnitPlaceholder,
                                    text: Binding(
                                        get: { ingredient.unit ?? "" },
                                        set: { viewModel.updateIngredientUnit($0, ingredientID: ingredient.id) }
                                    )
                                )
                                .textFieldStyle(AppTextFieldStyle())
                                .frame(width: 96)

                                Button {
                                    viewModel.removeIngredient(ingredient.id)
                                } label: {
                                    Image(systemName: "minus.circle")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(AppColors.textSecondary)
                                        .frame(width: 44, height: 44)
                                }
                                .accessibilityLabel(strings.createRemoveIngredient)
                            }

                            TextField(
                                strings.importIngredientNamePlaceholder,
                                text: Binding(
                                    get: { ingredient.name },
                                    set: { viewModel.updateIngredientName($0, ingredientID: ingredient.id) }
                                )
                            )
                            .textFieldStyle(AppTextFieldStyle())
                        }
                    }
                }

                Button(strings.createAddIngredient) {
                    viewModel.addIngredient()
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }
        }
    }

    private var stepsCard: some View {
        AppCard(padding: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text(strings.createStepsTitle)
                    .appText(AppTypography.bodyEmphasis)

                VStack(spacing: AppSpacing.md) {
                    ForEach(draft.steps) { step in
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            HStack {
                                Text(strings.createStepTitle(step.order))
                                    .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                                Spacer(minLength: 0)

                                Button {
                                    viewModel.removeStep(step.id)
                                } label: {
                                    Image(systemName: "minus.circle")
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(AppColors.textSecondary)
                                        .frame(width: 44, height: 44)
                                }
                                .accessibilityLabel(strings.createRemoveStep)
                            }

                            TextEditor(
                                text: Binding(
                                    get: { step.instruction },
                                    set: { viewModel.updateStepInstruction($0, stepID: step.id) }
                                )
                            )
                            .scrollContentBackground(.hidden)
                            .padding(AppSpacing.md)
                            .frame(minHeight: 120)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                                    .stroke(AppColors.divider, lineWidth: 1)
                            }

                            HStack(spacing: AppSpacing.sm) {
                                TextField(
                                    strings.createStepDurationPlaceholder,
                                    text: Binding(
                                        get: { step.durationMinutes.map(String.init) ?? "" },
                                        set: { viewModel.updateStepDuration($0, stepID: step.id) }
                                    )
                                )
                                .keyboardType(.numberPad)
                                .textFieldStyle(AppTextFieldStyle())
                                .frame(width: 86)

                                Text(strings.createMinutes)
                                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

                                Spacer(minLength: 0)
                            }
                        }
                    }
                }

                Button(strings.createAddStep) {
                    viewModel.addStep()
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }
        }
    }

    private var draft: ImportedRecipeDraft {
        viewModel.importedDraft ?? .empty
    }

    private var servingsText: String {
        draft.servings.map(String.init) ?? ""
    }

    private var warnings: [String] {
        draft.warnings
    }

    private var normalizedDraft: ImportedRecipeDraft {
        ImportedRecipeDraft(
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            servings: draft.servings,
            ingredients: draft.ingredients.filter {
                !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                $0.quantity != nil ||
                $0.unit != nil
            },
            steps: draft.steps
                .sorted { $0.order < $1.order }
                .filter { !$0.instruction.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty },
            warnings: draft.warnings
        )
    }

    private func canUseDraft(_ draft: ImportedRecipeDraft) -> Bool {
        !draft.title.isEmpty || !draft.ingredients.isEmpty || !draft.steps.isEmpty
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct ImportedRecipeReviewView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ImportedRecipeReviewView(
                viewModel: previewViewModel(warnings: []),
                onUseRecipe: { _ in },
                onCancel: {}
            )
            .previewDisplayName("Review")

            ImportedRecipeReviewView(
                viewModel: previewViewModel(warnings: ["Some quantities could not be determined with confidence."]),
                onUseRecipe: { _ in },
                onCancel: {}
            )
            .previewDisplayName("Warnings")
        }
        .environmentObject(AppState.previewOnboarded)
    }

    private static func previewViewModel(warnings: [String]) -> RecipePhotoImportViewModel {
        RecipePhotoImportViewModel(
            previewState: .reviewReady,
            language: .english,
            importedDraft: ImportedRecipeDraft(
                title: "Roasted tomatoes",
                servings: 4,
                ingredients: [
                    ImportedIngredientDraft(name: "Tomatoes", quantity: "8", unit: nil, originalText: "8 tomatoes"),
                    ImportedIngredientDraft(name: "Olive oil", quantity: "2", unit: "tbsp", originalText: "2 tbsp olive oil")
                ],
                steps: [
                    ImportedStepDraft(order: 1, instruction: "Heat the oven.", durationMinutes: 10, originalText: "Preheat oven 10 minutes."),
                    ImportedStepDraft(order: 2, instruction: "Roast until the edges soften.", durationMinutes: 30, originalText: "Roast 30 minutes.")
                ],
                warnings: warnings
            )
        )
    }
}
