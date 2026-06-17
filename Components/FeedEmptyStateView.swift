import SwiftUI

struct FeedEmptyStateView: View {
    var body: some View {
        EmptyStateView(
            systemImage: "fork.knife.circle",
            title: "Your feed is still quiet",
            message: "Follow cooks to see their dishes here, alongside recipes from your own kitchen."
        )
    }
}

struct FeedEmptyStateView_Previews: PreviewProvider {
    static var previews: some View {
        FeedEmptyStateView()
            .padding()
            .background(AppColors.background)
    }
}
