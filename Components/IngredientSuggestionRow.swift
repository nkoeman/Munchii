import SwiftUI

struct IngredientSuggestionRow: View {
    @EnvironmentObject private var appState: AppState
    let ingredient: Ingredient
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.sm) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(AppColors.primary)

                Text(ingredient.localizedName(for: appState.selectedLanguage))
                    .appText(AppTypography.body)

                Spacer()
            }
            .frame(minHeight: 44)
            .padding(.horizontal, AppSpacing.sm)
            .background(AppColors.elevatedSurface.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.small, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(strings.createAddIngredient) \(ingredient.localizedName(for: appState.selectedLanguage))")
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct IngredientSuggestionRow_Previews: PreviewProvider {
    static var previews: some View {
        IngredientSuggestionRow(ingredient: Ingredient(name: "Tomato")) {}
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
