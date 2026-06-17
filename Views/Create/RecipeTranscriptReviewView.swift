import SwiftUI

struct RecipeTranscriptReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @ObservedObject var viewModel: RecipeVoiceImportViewModel
    let onCancel: () -> Void
    let onRecordAgain: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.lg) {
                        AppSectionHeader(
                            title: strings.voiceTranscriptReviewTitle,
                            caption: strings.voiceTranscriptReviewCaption
                        )

                        transcriptCard

                        if let errorMessage = viewModel.errorMessage {
                            ValidationMessageView(message: errorMessage)
                        } else if !viewModel.canCreateDraftFromTranscript {
                            ValidationMessageView(message: strings.voiceTranscriptTooShort)
                        }

                        actionCard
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
            }
        }
        .onChange(of: viewModel.recordingState) { state in
            if state != .transcriptReady {
                dismiss()
            }
        }
    }

    private var transcriptCard: some View {
        AppCard(padding: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(spacing: AppSpacing.sm) {
                    Image(systemName: "waveform.and.mic")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(AppColors.primary)
                        .frame(width: 44, height: 44)
                        .background(AppColors.background)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))

                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Text(strings.voiceRecorded)
                            .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                        Text(viewModel.formattedDuration)
                            .appText(AppTypography.bodyEmphasis)
                    }
                }

                TextEditor(
                    text: Binding(
                        get: { viewModel.transcript },
                        set: viewModel.updateTranscript
                    )
                )
                .font(.body)
                .foregroundStyle(AppColors.textPrimary)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 220)
                .padding(.horizontal, AppSpacing.sm)
                .padding(.vertical, AppSpacing.sm)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }
                .accessibilityLabel(strings.voiceTranscriptReviewTitle)

                Text(strings.voiceImportPrivacy)
                    .appText(AppTypography.caption, color: AppColors.textTertiary, lineSpacing: 2)
            }
        }
    }

    private var actionCard: some View {
        AppCard(padding: AppSpacing.md) {
            VStack(spacing: AppSpacing.sm) {
                Button(strings.voiceCreateRecipeDraft) {
                    Task {
                        await viewModel.createRecipeDraftFromTranscript()
                    }
                }
                .buttonStyle(AppPrimaryButtonStyle())
                .disabled(!viewModel.canCreateDraftFromTranscript || viewModel.isProcessing)

                Button(strings.voiceRecordAgain) {
                    dismiss()
                    onRecordAgain()
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct RecipeTranscriptReviewView_Previews: PreviewProvider {
    static var previews: some View {
        let appState = AppState.previewOnboarded

        Group {
            NavigationStack {
                RecipeTranscriptReviewView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .transcriptReady,
                        language: .english,
                        elapsedSeconds: 92,
                        audioFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a"),
                        transcript: "This is pasta for four people.\nUse 400 grams spaghetti, two cloves garlic, olive oil, and parmesan.\nBoil the pasta. Saute the garlic. Toss everything together."
                    ),
                    onCancel: {},
                    onRecordAgain: {}
                )
                .environmentObject(appState)
            }
            .previewDisplayName("Transcript Review")

            NavigationStack {
                RecipeTranscriptReviewView(
                    viewModel: RecipeVoiceImportViewModel(
                        previewState: .transcriptReady,
                        language: .english,
                        elapsedSeconds: 12,
                        audioFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a"),
                        transcript: "Pasta for two."
                    ),
                    onCancel: {},
                    onRecordAgain: {}
                )
                .environmentObject(appState)
            }
            .previewDisplayName("Transcript Too Short")
        }
    }
}
