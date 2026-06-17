import Foundation

#if canImport(FirebaseCore)
import FirebaseCore
#endif

enum FirebaseBootstrap {
    private static var hasConfigured = false

    static func configureIfAvailable() {
        #if canImport(FirebaseCore)
        guard !hasConfigured else { return }

        FirebaseApp.configure()
        hasConfigured = true
        #endif
    }
}
