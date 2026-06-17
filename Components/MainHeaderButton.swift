import SwiftUI

struct MainHeaderButton: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 19, weight: .medium))
            .foregroundStyle(AppColors.textPrimary)
            .frame(width: 44, height: 44)
            .background(Color.white, in: Circle())
            .overlay {
                Circle()
                    .stroke(AppColors.divider, lineWidth: 1)
            }
            .contentShape(Circle())
    }
}

struct MainHeaderProfileButton: View {
    let user: User?

    var body: some View {
        Group {
            if let user {
                AvatarView(initials: user.avatarInitials, size: 30)
                    .frame(width: 44, height: 44)
            } else {
                MainHeaderButton(symbol: "person.crop.circle")
            }
        }
    }
}

struct MainHeaderButton_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 12) {
            MainHeaderButton(symbol: "magnifyingglass")
            MainHeaderButton(symbol: "bell")
            MainHeaderProfileButton(user: MockDataService.shared.currentUser())
        }
        .environmentObject(AppState.previewOnboarded)
        .padding()
        .background(AppColors.background)
    }
}
