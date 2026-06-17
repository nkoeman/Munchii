import SwiftUI

struct RootView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            if appState.isRestoringSession {
                ProgressView()
                    .tint(AppColors.primary)
            } else {
                currentScreen
            }
        }
        .animation(.easeInOut(duration: 0.22), value: appState.isLoggedIn)
        .animation(.easeInOut(duration: 0.22), value: appState.hasCompletedOnboarding)
        .task {
            await appState.restoreSessionIfPossible()
        }
    }

    @ViewBuilder
    private var currentScreen: some View {
        if !appState.isLoggedIn {
            LoginView()
                .transition(.opacity)
        } else if !appState.hasCompletedOnboarding {
            OnboardingFlowView()
                .transition(.opacity.combined(with: .move(edge: .trailing)))
        } else {
            MainTabView()
                .transition(.opacity)
        }
    }
}

struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            RootView()
                .environmentObject(AppState.previewLoggedOut)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Logged Out")

            RootView()
                .environmentObject(AppState.previewLoggedIn)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Onboarding")

            RootView()
                .environmentObject(AppState.previewOnboarded)
                .environmentObject(AppServices.mock)
                .previewDisplayName("Main Tabs")
        }
    }
}
