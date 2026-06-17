import SwiftUI

struct MunchiiTag: View {
    let title: String
    var foreground: Color = AppColors.primary
    var background: Color = AppColors.greenSoft

    var body: some View {
        Text(title)
            .appText(AppTypography.captionEmphasis, color: foreground, lineSpacing: 1)
            .padding(.horizontal, AppSpacing.sm)
            .frame(minHeight: 30)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.pill, style: .continuous))
    }
}

struct MunchiiChip: View {
    let title: String
    var isSelected: Bool = false

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Text(title)
                .appText(AppTypography.captionEmphasis, color: isSelected ? AppColors.primary : AppColors.textSecondary, lineSpacing: 1)

            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppColors.primary)
            }
        }
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: 34)
        .background(isSelected ? AppColors.greenSoft : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.chip, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadii.chip, style: .continuous)
                .stroke(isSelected ? AppColors.primary.opacity(0.25) : AppColors.divider, lineWidth: 1)
        }
    }
}

struct StoryRing<Content: View>: View {
    var size: CGFloat = 64
    var isMuted: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    AngularGradient(
                        colors: isMuted
                            ? [AppColors.divider, AppColors.divider]
                            : [AppColors.primary, AppColors.accentWarm, AppColors.accentRed, AppColors.primary],
                        center: .center
                    )
                )

            Circle()
                .fill(Color.white)
                .padding(2.5)

            content()
                .clipShape(Circle())
                .padding(5.5)
        }
        .frame(width: size, height: size)
    }
}
