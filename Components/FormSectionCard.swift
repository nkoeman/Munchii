import SwiftUI

struct FormSectionCard<Content: View>: View {
    let title: String
    var caption: String?
    private let content: Content

    init(title: String, caption: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.caption = caption
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            AppSectionHeader(title: title, caption: caption)
            content
        }
        .appCard(padding: AppSpacing.md)
    }
}

struct FormSectionCard_Previews: PreviewProvider {
    static var previews: some View {
        FormSectionCard(title: "Recipe Title", caption: "A quiet working title is enough.") {
            Text("Late summer tomato tart")
                .appText(AppTypography.body)
        }
        .padding()
        .background(AppColors.background)
    }
}
