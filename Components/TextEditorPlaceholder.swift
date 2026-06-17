import SwiftUI

struct TextEditorPlaceholder: View {
    @Binding var text: String
    let placeholder: String
    var minHeight: CGFloat = 124
    var isFocused: FocusState<Bool>.Binding?

    var body: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $text)
                .font(AppTypography.body)
                .foregroundStyle(AppColors.textPrimary)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, AppSpacing.sm)
                .padding(.vertical, AppSpacing.xs)
                .frame(minHeight: minHeight)
                .background(AppColors.elevatedSurface)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                        .stroke(AppColors.divider.opacity(0.7), lineWidth: 1)
                }
                .applyFocusState(isFocused)

            if text.isEmpty {
                Text(placeholder)
                    .appText(AppTypography.body, color: AppColors.textSecondary.opacity(0.75))
                    .padding(.horizontal, AppSpacing.md)
                    .padding(.vertical, AppSpacing.md)
                    .allowsHitTesting(false)
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func applyFocusState(_ focusBinding: FocusState<Bool>.Binding?) -> some View {
        if let focusBinding {
            focused(focusBinding)
        } else {
            self
        }
    }
}

struct TextEditorPlaceholder_Previews: PreviewProvider {
    struct PreviewWrapper: View {
        @State private var text = ""

        var body: some View {
            TextEditorPlaceholder(
                text: $text,
                placeholder: "1 bunch herbs\nA little olive oil\nSea salt"
            )
            .padding()
            .background(AppColors.background)
        }
    }

    static var previews: some View {
        PreviewWrapper()
    }
}
