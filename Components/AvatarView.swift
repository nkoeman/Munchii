import SwiftUI

struct AvatarView: View {
    @EnvironmentObject private var appState: AppState
    let initials: String
    var size: CGFloat = 44
    var showsRing = false

    var body: some View {
        ZStack {
            if showsRing {
                StoryRing(size: size) {
                    avatarContent
                }
            } else {
                avatarContent
            }
        }
        .accessibilityLabel(strings.avatarLabel(for: initials))
    }

    private var avatarContent: some View {
        Text(initials)
            .font(.munchiiDisplay(size: size * 0.34))
            .foregroundStyle(AppColors.primary)
            .frame(width: size, height: size)
            .background(AppColors.greenSoft)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .stroke(Color.white.opacity(0.92), lineWidth: 2)
            }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct AvatarView_Previews: PreviewProvider {
    static var previews: some View {
        AvatarView(initials: "FS", size: 72, showsRing: true)
            .environmentObject(AppState.previewOnboarded)
            .padding()
            .background(AppColors.background)
    }
}
