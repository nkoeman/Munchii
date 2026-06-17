import SwiftUI

struct StatView: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: AppSpacing.xxs) {
            Text(value)
                .appText(AppTypography.statNumber)

            Text(label)
                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                .textCase(.uppercase)
        }
        .frame(maxWidth: .infinity, minHeight: 52)
        .accessibilityElement(children: .combine)
    }
}

struct StatView_Previews: PreviewProvider {
    static var previews: some View {
        HStack {
            StatView(value: "18", label: "Posts")
            StatView(value: "284", label: "Followers")
            StatView(value: "96", label: "Following")
        }
        .padding()
        .background(AppColors.background)
    }
}
