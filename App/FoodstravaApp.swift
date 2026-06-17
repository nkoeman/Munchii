import SwiftUI

@main
struct MunchiiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var services: AppServices
    @StateObject private var appState: AppState

    init() {
        FirebaseBootstrap.configureIfAvailable()

        let services = AppServices.firebaseReady
        _services = StateObject(wrappedValue: services)
        _appState = StateObject(wrappedValue: AppState(services: services))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(services)
                .environment(\.locale, Locale(identifier: appState.selectedLanguage.localeIdentifier))
                .tint(AppColors.primary)
                .onOpenURL { url in
                    _ = AppDelegate.handleOpenURL(url)
                }
        }
    }
}
