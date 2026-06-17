import SwiftUI

struct CommentInputView: View {
    @Binding var text: String
    let isSubmitting: Bool
    let maxLength: Int
    var language: AppLanguage = .english
    var onSubmit: () -> Void

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSubmit: Bool {
        !trimmedText.isEmpty && !isSubmitting && text.count <= maxLength
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: AppSpacing.sm) {
            TextField(strings.addNotePlaceholder, text: $text, axis: .vertical)
                .font(AppTypography.body)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1...4)
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.sm)
                .frame(minHeight: 48)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }

            Button(action: onSubmit) {
                Image(systemName: isSubmitting ? "hourglass" : "paperplane")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(canSubmit ? Color.white : AppColors.textSecondary)
                    .frame(width: 48, height: 48)
                    .background(canSubmit ? AppColors.primary : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppRadii.button, style: .continuous)
                            .stroke(canSubmit ? AppColors.primary.opacity(0.25) : AppColors.divider, lineWidth: 1)
                    }
            }
            .disabled(!canSubmit)
            .accessibilityLabel(strings.addCommentAccessibility)
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.md)
        .background(AppColors.background)
        .onChange(of: text) { newValue in
            if newValue.count > maxLength {
                text = String(newValue.prefix(maxLength))
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: language)
    }
}

struct CommentInputView_Previews: PreviewProvider {
    static var previews: some View {
        CommentInputView(
            text: .constant(""),
            isSubmitting: false,
            maxLength: 300
        ) {}
        .background(AppColors.background)
    }
}
