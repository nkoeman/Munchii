import SwiftUI

struct CookCompletionView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState

    let recipeTitle: String
    let onShare: () -> Void
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.xl) {
                Spacer()

                AppCard(padding: AppSpacing.lg) {
                    VStack(spacing: AppSpacing.md) {
                        Text(strings.cookCompletionTitle)
                            .appText(AppTypography.sectionTitle)
                            .multilineTextAlignment(.center)

                        Text(recipeTitle)
                            .appText(AppTypography.body, color: AppColors.textSecondary, lineSpacing: 2)
                            .multilineTextAlignment(.center)
                    }
                }

                Button(strings.cookCompletionShare) {
                    dismiss()
                    onShare()
                }
                .buttonStyle(AppPrimaryButtonStyle())

                Button(strings.cookCompletionSkip) {
                    dismiss()
                    onSkip()
                }
                .buttonStyle(AppSecondaryButtonStyle())

                Spacer()
            }
            .padding(.horizontal, AppSpacing.pageHorizontal)
            .padding(.vertical, AppSpacing.pageVertical)
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct CookCompletionView_Previews: PreviewProvider {
    static var previews: some View {
        CookCompletionView(recipeTitle: "Late Summer Tomato Tart", onShare: {}, onSkip: {})
            .environmentObject(AppState.previewOnboarded)
    }
}

