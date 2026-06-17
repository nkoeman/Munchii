import SwiftUI

struct MenuEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState

    let title: String
    let actionTitle: String
    @Binding var name: String
    let errorMessage: String?
    let onSave: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    AppCard {
                        VStack(alignment: .leading, spacing: AppSpacing.sm) {
                            Text(strings.menuName)
                                .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                            TextField(strings.menuNamePlaceholder, text: $name)
                                .textFieldStyle(AppTextFieldStyle())
                                .textInputAutocapitalization(.words)
                                .disableAutocorrection(false)
                        }
                    }

                    if let errorMessage {
                        ValidationMessageView(message: errorMessage)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, AppSpacing.pageHorizontal)
                .padding(.vertical, AppSpacing.pageVertical)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(strings.genericCancel) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .principal) {
                    Text(title)
                        .appText(AppTypography.sectionTitle)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(actionTitle) {
                        onSave()
                    }
                }
            }
        }
        .presentationDetents([.height(260)])
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}
