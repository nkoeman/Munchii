import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            ZStack {
                Circle()
                    .fill(AppColors.greenSoft)
                    .frame(width: 72, height: 72)

                Image(systemName: systemImage)
                    .font(.system(size: 28, weight: .regular))
                    .foregroundStyle(AppColors.primary)
            }

            VStack(spacing: AppSpacing.xs) {
                Text(title)
                    .appText(AppTypography.cardTitle)
                    .multilineTextAlignment(.center)

                Text(message)
                    .appText(AppTypography.body, color: AppColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.xxl)
        .appCard(padding: AppSpacing.xl)
    }
}

struct EmptyStateView_Previews: PreviewProvider {
    static var previews: some View {
        EmptyStateView(
            systemImage: "fork.knife",
            title: "A quiet table",
            message: "New recipes will appear here as soon as your circle starts cooking."
        )
        .padding()
        .background(AppColors.background)
    }
}
