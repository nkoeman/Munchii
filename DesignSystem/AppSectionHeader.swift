import SwiftUI

struct AppSectionHeader: View {
    let title: String
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(title)
                .appText(AppTypography.sectionTitle)

            if let caption, !caption.isEmpty {
                Text(caption)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AppSectionHeader_Previews: PreviewProvider {
    static var previews: some View {
        AppSectionHeader(title: "Ingredients", caption: "Keep this short and seasonal.")
            .padding()
            .background(AppColors.background)
    }
}
