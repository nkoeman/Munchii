import SwiftUI

struct FeedLoadingCardView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        AppCard(padding: AppSpacing.sm) {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(spacing: AppSpacing.sm) {
                    Circle()
                        .fill(AppColors.greenSoft)
                        .frame(width: 42, height: 42)

                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        skeleton(width: 128, height: 10)
                        skeleton(width: 86, height: 8)
                    }

                    Spacer()
                }
                .padding(.horizontal, AppSpacing.xs)
                .padding(.top, AppSpacing.xs)

                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    skeleton(width: 230, height: 18)
                    skeleton(width: 290, height: 10)
                }
                .padding(.horizontal, AppSpacing.xs)

                RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
                    .fill(AppColors.creamSoft)
                    .frame(height: 292)

                HStack(spacing: AppSpacing.xs) {
                    skeleton(width: 78, height: 32, radius: 16)
                    skeleton(width: 96, height: 32, radius: 16)
                    skeleton(width: 64, height: 32, radius: 16)
                }
                .padding(.horizontal, AppSpacing.xs)
                .padding(.bottom, AppSpacing.xs)
            }
        }
        .opacity(0.82)
        .accessibilityLabel(strings.loadingRecipePost)
    }

    private func skeleton(width: CGFloat, height: CGFloat, radius: CGFloat = 5) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(AppColors.divider.opacity(0.7))
            .frame(width: width, height: height)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct FeedLoadingCardView_Previews: PreviewProvider {
    static var previews: some View {
        FeedLoadingCardView()
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
