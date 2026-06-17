import SwiftUI

struct RecipeVoiceImportView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: RecipeVoiceImportViewModel
    private let onUseRecipe: (ImportedRecipeDraft) -> Void

    @MainActor
    init(onUseRecipe: @escaping (ImportedRecipeDraft) -> Void = { _ in }) {
        _viewModel = StateObject(wrappedValue: RecipeVoiceImportViewModel())
        self.onUseRecipe = onUseRecipe
    }

    @MainActor
    init(
        viewModel: RecipeVoiceImportViewModel,
        onUseRecipe: @escaping (ImportedRecipeDraft) -> Void = { _ in }
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onUseRecipe = onUseRecipe
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xl) {
                    AppSectionHeader(
                        title: strings.voiceImportTitle,
                        caption: strings.voiceImportGuidance
                    )

                    AppCard(padding: AppSpacing.lg) {
                        VStack(spacing: AppSpacing.lg) {
                            helperBlock
                            recorderButton
                            durationBlock
                            actionRow
                        }
                        .frame(maxWidth: .infinity)
                    }

                    if let statusMessage = viewModel.statusMessage {
                        processingCard(message: statusMessage)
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
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(strings.genericCancel) {
                    viewModel.cancel()
                    dismiss()
                }
                .foregroundStyle(AppColors.textSecondary)
            }
        }
        .sheet(isPresented: reviewSheetBinding) {
            ImportedRecipeReviewView(
                viewModel: viewModel,
                onUseRecipe: { draft in
                    onUseRecipe(draft)
                    viewModel.finishReview()
                },
                onCancel: {
                    viewModel.cancelReview()
                }
            )
            .environmentObject(appState)
        }
        .task {
            viewModel.updateLanguage(appState.selectedLanguage)
        }
        .onReceive(appState.$selectedLanguage) { language in
            viewModel.updateLanguage(language)
        }
        .onDisappear {
            let preservesTemporaryState: Bool = viewModel.recordingState == .reviewReady
            if !preservesTemporaryState {
                viewModel.cleanup()
            }
        }
    }

    private var reviewSheetBinding: Binding<Bool> {
        Binding(
            get: { viewModel.recordingState == .reviewReady && viewModel.importedDraft != nil },
            set: { isPresented in
                if !isPresented, viewModel.recordingState == .reviewReady {
                    viewModel.cancelReview()
                }
            }
        )
    }

    private var helperBlock: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: "mic")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(AppColors.primary)
                    .frame(width: 44, height: 44)
                    .background(AppColors.background)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))

                Text(strings.voiceImportHelperTitle)
                    .appText(AppTypography.bodyEmphasis)
            }

            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(strings.voiceImportHelperBody)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)

                Text(strings.voiceImportExample)
                    .appText(AppTypography.caption, color: AppColors.textTertiary, lineSpacing: 2)
            }

            HStack(alignment: .top, spacing: AppSpacing.sm) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(AppColors.textTertiary)
                    .padding(.top, 2)

                Text(strings.voiceImportPrivacy)
                    .appText(AppTypography.caption, color: AppColors.textTertiary, lineSpacing: 2)
            }
        }
    }

    private var recorderButton: some View {
        Button {
            Task {
                if viewModel.isRecording {
                    await viewModel.stop()
                } else {
                    await viewModel.start()
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(viewModel.isRecording ? AppColors.accentRed.opacity(0.14) : AppColors.primary.opacity(0.12))
                    .frame(width: 156, height: 156)

                Circle()
                    .fill(Color.white)
                    .frame(width: 112, height: 112)
                    .overlay {
                        Circle()
                            .stroke(AppColors.divider, lineWidth: 1)
                    }

                Image(systemName: viewModel.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(viewModel.isRecording ? AppColors.accentRed : AppColors.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isProcessing)
        .accessibilityLabel(viewModel.isRecording ? strings.voiceStopRecording : strings.voiceStartRecording)
    }

    private var durationBlock: some View {
        VStack(spacing: AppSpacing.xs) {
            if viewModel.isRecording {
                HStack(spacing: AppSpacing.xs) {
                    Circle()
                        .fill(AppColors.accentRed)
                        .frame(width: 8, height: 8)

                    Text(strings.voiceRecording)
                        .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)
                }
            } else if viewModel.recordingState == .recorded {
                Text(strings.voiceRecorded)
                    .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)
            }

            Text(viewModel.formattedDuration)
                .font(.custom("InstrumentSerif-Italic", size: 42, relativeTo: .largeTitle))
                .foregroundStyle(AppColors.textPrimary)
                .accessibilityLabel(strings.voiceDurationAccessibility(viewModel.formattedDuration))

            Text(strings.voiceDurationLimit(viewModel.maxRecordingDurationSeconds / 60))
                .appText(AppTypography.caption, color: AppColors.textTertiary, lineSpacing: 1)
        }
        .frame(maxWidth: .infinity)
    }

    private var actionRow: some View {
        VStack(spacing: AppSpacing.sm) {
            switch viewModel.recordingState {
            case .recorded:
                Button(strings.voiceCreateRecipeDraft) {
                    Task {
                        await viewModel.transcribeRecording()
                    }
                }
                .buttonStyle(AppPrimaryButtonStyle())

                HStack(spacing: AppSpacing.sm) {
                    Button(strings.voiceRecordAgain) {
                        viewModel.recordAgain()
                    }
                    .buttonStyle(AppSecondaryButtonStyle())

                    Button(strings.genericCancel) {
                        viewModel.cancel()
                        dismiss()
                    }
                    .buttonStyle(AppSecondaryButtonStyle())
                }
            case .recording:
                Button(strings.voiceStopRecording) {
                    Task {
                        await viewModel.stop()
                    }
                }
                .buttonStyle(AppPrimaryButtonStyle())
            case .transcribing, .structuringRecipe:
                Button(strings.genericLoading) {}
                    .buttonStyle(AppPrimaryButtonStyle())
                    .disabled(true)
            default:
                Button(strings.voiceStartRecording) {
                    Task {
                        await viewModel.start()
                    }
                }
                .buttonStyle(AppPrimaryButtonStyle())
            }
        }
    }

    private func processingCard(message: String) -> some View {
        AppCard(padding: AppSpacing.md) {
            HStack(spacing: AppSpacing.md) {
                ProgressView()
                    .tint(AppColors.primary)
                    .frame(width: 44, height: 44)

                Text(message)
                    .appText(AppTypography.bodyEmphasis)

                Spacer(minLength: 0)
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct RecipeVoiceImportView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                RecipeVoiceImportView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .recorded,
                        language: .english,
                        elapsedSeconds: 162,
                        audioFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a")
                    )
                )
                .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Recorded")

            NavigationStack {
                RecipeVoiceImportView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .transcribing,
                        language: .english,
                        elapsedSeconds: 162,
                        audioFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a")
                    )
                )
                .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Transcribing")

            NavigationStack {
                RecipeVoiceImportView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .structuringRecipe,
                        language: .english,
                        elapsedSeconds: 162,
                        audioFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a"),
                        transcript: "This is pasta for four people. Use 400 grams spaghetti and olive oil."
                    )
                )
                .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Structuring")

            NavigationStack {
                RecipeVoiceImportView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .reviewReady,
                        language: .english,
                        elapsedSeconds: 162,
                        audioFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a"),
                        importedDraft: ImportedRecipeDraft(
                            title: "Tomato pasta",
                            servings: 4,
                            ingredients: [
                                ImportedIngredientDraft(name: "Spaghetti", quantity: "400", unit: "g"),
                                ImportedIngredientDraft(name: "Tomatoes", quantity: "6")
                            ],
                            steps: [
                                ImportedStepDraft(order: 1, instruction: "Boil the pasta.", durationMinutes: 10),
                                ImportedStepDraft(order: 2, instruction: "Cook the tomatoes.", durationMinutes: 15)
                            ]
                        )
                    )
                )
                .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Review Ready")

            NavigationStack {
                RecipeVoiceImportView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .failed,
                        language: .english,
                        elapsedSeconds: 3,
                        errorMessage: AppStrings(language: .english).voiceRecordingTooShort
                    )
                )
                .environmentObject(AppState.previewOnboarded)
            }
            .previewDisplayName("Error")
        }
    }
}
