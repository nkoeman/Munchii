import SwiftUI

struct RecipeOCRTextReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @Binding var text: String
    let isRecognizing: Bool
    let onDone: () -> Void
    let onTryAnotherPhoto: () -> Void

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.lg) {
                AppSectionHeader(
                    title: strings.ocrExtractedTextTitle,
                    caption: strings.ocrExtractedTextCaption
                )

                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .padding(AppSpacing.md)
                    .frame(minHeight: 320)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous)
                            .stroke(AppColors.divider, lineWidth: 1)
                    }

                HStack(spacing: AppSpacing.md) {
                    Button(strings.ocrTryAnotherPhoto) {
                        dismiss()
                        onTryAnotherPhoto()
                    }
                    .buttonStyle(AppSecondaryButtonStyle())

                    Button(strings.genericDone) {
                        dismiss()
                        onDone()
                    }
                    .buttonStyle(AppPrimaryButtonStyle(isDisabled: isRecognizing || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                    .disabled(isRecognizing || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Button(strings.ocrCopyText) {
                    UIPasteboard.general.string = text
                }
                .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)
                .frame(minHeight: 44)
            }
            .padding(.horizontal, AppSpacing.pageHorizontal)
            .padding(.vertical, AppSpacing.pageVertical)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct RecipeOCRTextReviewView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            RecipeOCRTextReviewView(
                text: .constant("Ingredients\n2 tomatoes\n1 onion\n\nSteps\nChop everything.\nCook slowly."),
                isRecognizing: false,
                onDone: {},
                onTryAnotherPhoto: {}
            )
        }
        .environmentObject(AppState.previewOnboarded)
    }
}
