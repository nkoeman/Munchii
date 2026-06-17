import SwiftUI

struct RemoteRecipeImageView: View {
    @EnvironmentObject private var appState: AppState
    let urlString: String
    var height: CGFloat = 292

    var body: some View {
        ZStack {
            if let url = URL(string: urlString) {
                AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.2))) { phase in
                    switch phase {
                    case .empty:
                        loadingState
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: height)
                    case .failure:
                        failureState
                    @unknown default:
                        loadingState
                    }
                }
            } else {
                failureState
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
        .accessibilityLabel(strings.recipePhoto)
    }

    private var loadingState: some View {
        RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
            .fill(AppColors.elevatedSurface)
            .overlay {
                VStack(spacing: AppSpacing.sm) {
                    ProgressView()
                        .tint(AppColors.primary)

                    Text(strings.loadingImage)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                }
            }
    }

    private var failureState: some View {
        RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
            .fill(AppColors.elevatedSurface)
            .overlay {
                VStack(spacing: AppSpacing.sm) {
                    Image(systemName: "photo")
                        .font(.system(size: 28, weight: .regular))
                        .foregroundStyle(AppColors.primary)

                    Text(strings.imageUnavailable)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                }
            }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct RemoteRecipeImageView_Previews: PreviewProvider {
    static var previews: some View {
        RemoteRecipeImageView(urlString: "https://example.com/image.jpg")
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
