import SwiftUI

struct ImagePlaceholderView: View {
    @EnvironmentObject private var appState: AppState
    let theme: RecipeImageTheme
    var height: CGFloat = 260

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            theme.backgroundColor,
                            theme.backgroundColor.opacity(0.72),
                            AppColors.elevatedSurface
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            VStack(spacing: AppSpacing.sm) {
                Image(systemName: theme.symbolName)
                    .font(.system(size: 32, weight: .regular))
                    .foregroundStyle(theme.accentColor)

                Capsule()
                    .fill(theme.accentColor.opacity(0.25))
                    .frame(width: 84, height: 8)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
        .accessibilityLabel(strings.recipeImagePlaceholder)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

extension RecipeImageTheme {
    static func placeholder(for identifier: String) -> RecipeImageTheme {
        RecipeImageTheme(rawValue: identifier) ?? .garden
    }
}

struct ImagePlaceholderView_Previews: PreviewProvider {
    static var previews: some View {
        ImagePlaceholderView(theme: .garden)
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
