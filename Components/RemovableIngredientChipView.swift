import SwiftUI

struct RemovableIngredientChipView: View {
    @EnvironmentObject private var appState: AppState
    let ingredient: Ingredient
    let onRemove: () -> Void

    var body: some View {
        Button(action: onRemove) {
            HStack(spacing: AppSpacing.xs) {
                Text(ingredient.localizedName(for: appState.selectedLanguage))
                    .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)

                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(AppColors.primary)
            }
            .padding(.horizontal, AppSpacing.sm)
            .frame(minHeight: 34)
            .background(AppColors.greenSoft)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.chip, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.chip, style: .continuous)
                    .stroke(AppColors.primary.opacity(0.3), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(strings.createRemoveIngredient) \(ingredient.localizedName(for: appState.selectedLanguage))")
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct RemovableIngredientChipView_Previews: PreviewProvider {
    static var previews: some View {
        RemovableIngredientChipView(ingredient: Ingredient(name: "Basil")) {}
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
