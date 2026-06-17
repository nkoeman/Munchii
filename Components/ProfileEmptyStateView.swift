import SwiftUI

struct ProfileEmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        EmptyStateView(
            systemImage: "book.closed",
            title: title,
            message: message
        )
    }
}

struct ProfileEmptyStateView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileEmptyStateView(title: "No recipes yet", message: "Once you publish a dish, it will live here.")
            .padding()
            .background(AppColors.background)
    }
}
