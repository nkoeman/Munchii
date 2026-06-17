import SwiftUI

struct ValidationMessageView: View {
    let message: String
    var isSuccess = false

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.xs) {
            Image(systemName: isSuccess ? "checkmark.circle" : "info.circle")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(isSuccess ? AppColors.primary : AppColors.accentRed)
                .frame(width: 20, height: 20)

            Text(message)
                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)

            Spacer(minLength: 0)
        }
        .padding(AppSpacing.sm)
        .background(isSuccess ? AppColors.greenSoft.opacity(0.65) : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.small, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadii.small, style: .continuous)
                .stroke(isSuccess ? AppColors.primary.opacity(0.18) : AppColors.divider, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

struct ValidationMessageView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: AppSpacing.sm) {
            ValidationMessageView(message: "Select at least one ingredient.")
            ValidationMessageView(message: "Recipe added to your feed.", isSuccess: true)
        }
        .padding()
        .background(AppColors.background)
    }
}
