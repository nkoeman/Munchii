import Combine
import Foundation

enum AppTab: Hashable {
    case explore
    case create
    case cookbook
}

final class AppState: ObservableObject {
    @Published var isLoggedIn: Bool
    @Published var hasCompletedOnboarding: Bool
    @Published var currentUser: User?
    @Published var onboardingAnswers: OnboardingAnswers
    @Published var selectedTab: AppTab = .explore
    @Published var selectedLanguage: AppLanguage
    @Published private(set) var followingUserIDs: [User.ID] = []
    @Published private(set) var unreadNotificationCount = 0
    @Published private(set) var isRestoringSession = false
    @Published private(set) var isDemoSession = false

    private let services: AppServices
    private var hasAttemptedSessionRestore = false

    init(
        isLoggedIn: Bool = false,
        hasCompletedOnboarding: Bool = false,
        currentUser: User? = nil,
        onboardingAnswers: OnboardingAnswers = OnboardingAnswers(),
        services: AppServices = .mock
    ) {
        let initialLanguage = AppLanguage.storedOrDeviceDefault()
        self.isLoggedIn = isLoggedIn
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.currentUser = currentUser
        self.onboardingAnswers = onboardingAnswers
        self.selectedLanguage = currentUser?.preferredLanguage ?? initialLanguage
        self.services = services
        saveLanguagePreferenceLocally()
    }

    @MainActor
    func restoreSessionIfPossible() async {
        guard !hasAttemptedSessionRestore else { return }
        hasAttemptedSessionRestore = true
        isRestoringSession = true

        defer { isRestoringSession = false }

        do {
            guard let session = try await services.authService.getCurrentSession() else { return }
            try await handleSuccessfulLogin(session)
        } catch {
            logout()
        }
    }

    @MainActor
    func signInWithApple() async throws {
        let session = try await services.authService.signInWithApple()
        try await handleSuccessfulLogin(session)
    }

    @MainActor
    func signInWithGoogle() async throws {
        let session = try await services.authService.signInWithGoogle()
        try await handleSuccessfulLogin(session)
    }

    @MainActor
    func signInWithEmail(email: String, password: String) async throws {
        let session = try await services.authService.signInWithEmail(email: email, password: password)
        try await handleSuccessfulLogin(session)
    }

    @MainActor
    func createAccountWithEmail(email: String, password: String, displayName: String?) async throws {
        let session = try await services.authService.createAccountWithEmail(
            email: email,
            password: password,
            displayName: displayName
        )
        try await handleSuccessfulLogin(session)
    }

    @MainActor
    func sendPasswordReset(email: String) async throws {
        try await services.authService.sendPasswordReset(email: email)
    }

    @MainActor
    func loginAsDemoUser() async throws {
        let session = try await services.authService.signInDemo()
        try await handleSuccessfulLogin(session)
    }

    @MainActor
    func completeOnboarding(_ answers: OnboardingAnswers, publicUsername: String) async throws {
        guard let currentUser else { return }

        var completedAnswers = answers
        completedAnswers.userID = currentUser.id
        completedAnswers.completedAt = Date()

        if !isDemoSession {
            let usernameUpdatedUser = try await services.userService.claimPublicUsername(publicUsername, for: currentUser)
            let languageUpdatedUser = try await services.userService.updatePreferredLanguage(selectedLanguage, for: usernameUpdatedUser)
            try await services.onboardingService.saveOnboardingAnswers(completedAnswers, for: currentUser.id)
            self.currentUser = try await services.userService.setOnboardingCompleted(true, for: languageUpdatedUser)
        } else {
            self.currentUser = currentUser
                .updatedPublicUsername(publicUsername)
                .updatedPreferredLanguage(selectedLanguage)
                .withOnboardingCompleted(true)
        }

        onboardingAnswers = completedAnswers
        hasCompletedOnboarding = true
        selectedTab = .explore
        saveLanguagePreferenceLocally()
    }

    @MainActor
    func updateCurrentUser(displayName: String, bio: String) async throws {
        let baseUser = currentUser ?? MockDataService.shared.currentUser()

        if isDemoSession {
            let updatedUser = baseUser.updated(displayName: displayName, bio: bio)
            currentUser = updatedUser
            FeedService.shared.updateAuthor(updatedUser)
            return
        }

        let updatedUser = try await services.userService.updateUserProfile(
            baseUser,
            displayName: displayName,
            bio: bio
        )

        currentUser = updatedUser
        services.postService.updateAuthor(updatedUser)
    }

    @MainActor
    func updateLanguagePreference(_ language: AppLanguage) async throws {
        setLanguage(language)

        if let currentUser {
            self.currentUser = currentUser.updatedPreferredLanguage(language)
            services.postService.updateAuthor(self.currentUser!)
        }

        guard let currentUser, !isDemoSession else { return }
        let updatedUser = try await services.userService.updatePreferredLanguage(language, for: currentUser)
        self.currentUser = updatedUser
        services.postService.updateAuthor(updatedUser)
    }

    @MainActor
    func refreshUnreadNotificationCount() async {
        guard let currentUser, !isDemoSession else {
            unreadNotificationCount = 0
            return
        }

        unreadNotificationCount = (try? await services.notificationService.fetchUnreadCount(forUserID: currentUser.id)) ?? 0
    }

    @MainActor
    func refreshFollowingList() async {
        guard let currentUser else {
            followingUserIDs = []
            return
        }

        if isDemoSession {
            followingUserIDs = []
            return
        }

        followingUserIDs = (try? await services.userService.fetchFollowing(userID: currentUser.id)) ?? []
    }

    @MainActor
    func followUser(_ targetUser: User) async throws {
        guard let currentUser, currentUser.id != targetUser.id else { return }
        guard !followingUserIDs.contains(targetUser.id) else { return }

        followingUserIDs.append(targetUser.id)
        self.currentUser = currentUser.updatedFollowerCounts(followingDelta: 1)

        do {
            if !isDemoSession {
                try await services.userService.followUser(
                    currentUserID: currentUser.id,
                    targetUserID: targetUser.id
                )
                try? await services.notificationService.createNotification(
                    AppNotification(
                        id: "follow-\(currentUser.id)",
                        type: .follow,
                        recipientUserID: targetUser.id,
                        actorUserID: currentUser.id,
                        actorDisplayName: currentUser.displayName,
                        actorAvatarInitials: currentUser.avatarInitials,
                        actorProfileImageURL: currentUser.profileImageURL
                    )
                )
            }
        } catch {
            followingUserIDs.removeAll { $0 == targetUser.id }
            self.currentUser = currentUser
            throw error
        }
    }

    @MainActor
    func unfollowUser(_ targetUser: User) async throws {
        guard let currentUser, currentUser.id != targetUser.id else { return }
        guard followingUserIDs.contains(targetUser.id) else { return }

        followingUserIDs.removeAll { $0 == targetUser.id }
        self.currentUser = currentUser.updatedFollowerCounts(followingDelta: -1)

        do {
            if !isDemoSession {
                try await services.userService.unfollowUser(
                    currentUserID: currentUser.id,
                    targetUserID: targetUser.id
                )
            }
        } catch {
            followingUserIDs.append(targetUser.id)
            self.currentUser = currentUser
            throw error
        }
    }

    func logout() {
        try? services.authService.signOut()
        isLoggedIn = false
        hasCompletedOnboarding = false
        isDemoSession = false
        currentUser = nil
        followingUserIDs = []
        unreadNotificationCount = 0
        onboardingAnswers = OnboardingAnswers()
        selectedTab = .explore
    }

    func setLanguage(_ language: AppLanguage) {
        guard selectedLanguage != language else {
            saveLanguagePreferenceLocally()
            return
        }

        selectedLanguage = language

        if let currentUser {
            self.currentUser = currentUser.updatedPreferredLanguage(language)
        }

        saveLanguagePreferenceLocally()
    }

    func loadSavedLanguagePreference() {
        selectedLanguage = AppLanguage.storedOrDeviceDefault()
    }

    func saveLanguagePreferenceLocally() {
        UserDefaults.standard.set(selectedLanguage.rawValue, forKey: AppLanguageStorage.key)
    }

    func resetAppFlowForPreviewsIfHelpful() {
        logout()
    }

    @MainActor
    private func handleSuccessfulLogin(_ session: AuthSession) async throws {
        if session.isDemo {
            let resolvedUser = session.user.updatedPreferredLanguage(session.user.preferredLanguage ?? selectedLanguage)
            currentUser = resolvedUser
            followingUserIDs = []
            unreadNotificationCount = 0
            onboardingAnswers = OnboardingAnswers()
            hasCompletedOnboarding = resolvedUser.hasCompletedOnboarding
            isDemoSession = true
            isLoggedIn = true
            selectedTab = .explore
            if let preferredLanguage = resolvedUser.preferredLanguage {
                setLanguage(preferredLanguage)
            }
            return
        }

        let user = try await services.userService.createUserIfNeeded(session.user)
        let answers = try await services.onboardingService.fetchOnboardingAnswers(for: user.id)

        currentUser = user
        followingUserIDs = (try? await services.userService.fetchFollowing(userID: user.id)) ?? []
        unreadNotificationCount = (try? await services.notificationService.fetchUnreadCount(forUserID: user.id)) ?? 0
        onboardingAnswers = answers ?? OnboardingAnswers()
        hasCompletedOnboarding = user.hasCompletedOnboarding || onboardingAnswers.isComplete
        isDemoSession = session.isDemo
        isLoggedIn = true
        selectedTab = .explore
        setLanguage(user.preferredLanguage ?? selectedLanguage)
    }
}

enum MockLoginProvider {
    case apple
    case google
    case demo

    var user: User {
        switch self {
        case .apple:
            return User(
                displayName: "Apple Guest",
                username: "@appleguest",
                publicUsername: "appleguest",
                email: nil,
                bio: "Exploring a calmer way to collect recipes.",
                avatarInitials: "AG",
                authProvider: .demo,
                postCount: 0,
                followerCount: 0,
                followingCount: 0
            )
        case .google:
            return User(
                displayName: "Google Guest",
                username: "@googleguest",
                publicUsername: "googleguest",
                email: nil,
                bio: "Curious cook building a first recipe timeline.",
                avatarInitials: "GG",
                authProvider: .demo,
                postCount: 0,
                followerCount: 0,
                followingCount: 0
            )
        case .demo:
            return MockDataService.shared.currentUser()
        }
    }
}

extension AppState {
    static var previewLoggedOut: AppState {
        AppState()
    }

    static var previewLoggedIn: AppState {
        AppState(isLoggedIn: true, currentUser: MockDataService.shared.currentUser())
    }

    static var previewOnboarded: AppState {
        AppState(
            isLoggedIn: true,
            hasCompletedOnboarding: true,
            currentUser: MockDataService.shared.currentUser(),
            onboardingAnswers: OnboardingAnswers(
                favoriteCuisine: "Mediterranean",
                cookingLevel: "Home Cook",
                kitchenStyle: "Elegant & Refined"
            )
        )
    }
}
