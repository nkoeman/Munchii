import SwiftUI

struct AppTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .font(AppTypography.body)
            .foregroundStyle(AppColors.textPrimary)
            .padding(.horizontal, AppSpacing.md)
            .frame(minHeight: 52)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
}
