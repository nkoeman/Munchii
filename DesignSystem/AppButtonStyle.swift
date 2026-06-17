import SwiftUI

struct AppPrimaryButtonStyle: ButtonStyle {
    var isDisabled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.bodyEmphasis)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(isDisabled ? AppColors.textTertiary.opacity(0.45) : (configuration.isPressed ? AppColors.primaryPressed : AppColors.primary))
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
            .shadow(color: AppColors.primary.opacity(0.18), radius: 16, x: 0, y: 10)
            .opacity(configuration.isPressed ? 0.97 : 1)
            .scaleEffect(configuration.isPressed ? 0.992 : 1)
            .animation(.easeInOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct AppSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.bodyEmphasis)
            .foregroundStyle(AppColors.primary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color.white.opacity(configuration.isPressed ? 0.92 : 1))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                    .stroke(AppColors.primary.opacity(0.28), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
            .opacity(configuration.isPressed ? 0.95 : 1)
            .scaleEffect(configuration.isPressed ? 0.992 : 1)
            .animation(.easeInOut(duration: 0.14), value: configuration.isPressed)
    }
}
