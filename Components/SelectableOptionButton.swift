import SwiftUI

struct SelectableOptionButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: AppSpacing.sm) {
                Text(title)
                    .appText(AppTypography.bodyEmphasis)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(isSelected ? AppColors.primary : AppColors.textTertiary.opacity(0.8))
            }
            .padding(.horizontal, AppSpacing.md)
            .frame(minHeight: 56)
            .background(isSelected ? AppColors.greenSoft : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                    .stroke(isSelected ? AppColors.primary.opacity(0.5) : AppColors.divider, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct SelectableOptionButton_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: AppSpacing.sm) {
            SelectableOptionButton(title: "Mediterranean", isSelected: true) {}
            SelectableOptionButton(title: "French", isSelected: false) {}
        }
        .padding()
        .background(AppColors.background)
    }
}
