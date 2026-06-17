import SwiftUI

struct AppCardModifier: ViewModifier {
    var padding: CGFloat = AppSpacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.07), radius: 20, x: 0, y: 10)
    }
}

struct AppCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    init(padding: CGFloat = AppSpacing.md, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content.modifier(AppCardModifier(padding: padding))
    }
}

extension View {
    func appCard(padding: CGFloat = AppSpacing.md) -> some View {
        modifier(AppCardModifier(padding: padding))
    }
}
