import SwiftUI

struct CommentRowView: View {
    @EnvironmentObject private var appState: AppState
    let comment: Comment

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xs) {
                Text(comment.userDisplayName)
                    .appText(AppTypography.captionEmphasis)

                Text(relativeTimestamp)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
            }

            Text(comment.text)
                .appText(AppTypography.body, color: AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, AppSpacing.sm)
        .accessibilityElement(children: .combine)
    }

    private var relativeTimestamp: String {
        strings.relativeTimestamp(since: comment.createdAt)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct CommentRowView_Previews: PreviewProvider {
    static var previews: some View {
        CommentRowView(
            comment: Comment(
                postID: "preview-post",
                userID: "preview-user",
                userDisplayName: "Mara Vos",
                text: "Soft, balanced, and exactly the kind of dinner I would save for a quiet weekend."
            )
        )
        .environmentObject(AppState.previewOnboarded)
        .padding()
        .background(AppColors.background)
    }
}
