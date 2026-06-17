import Combine

final class AppServices: ObservableObject {
    let authService: AuthServiceProtocol
    let userService: UserServiceProtocol
    let onboardingService: OnboardingServiceProtocol
    let postService: PostServiceProtocol
    let storageService: StorageServiceProtocol
    let notificationService: NotificationServiceProtocol
    let exploreService: ExploreServiceProtocol
    let searchService: SearchServiceProtocol
    let cookbookService: CookbookServiceProtocol
    let ingredientService: IngredientServiceProtocol
    let recipeImportService: RecipeImportServiceProtocol
    let voiceTranscriptionService: VoiceTranscriptionServiceProtocol

    init(
        authService: AuthServiceProtocol,
        userService: UserServiceProtocol,
        onboardingService: OnboardingServiceProtocol,
        postService: PostServiceProtocol,
        storageService: StorageServiceProtocol,
        notificationService: NotificationServiceProtocol,
        exploreService: ExploreServiceProtocol,
        searchService: SearchServiceProtocol,
        cookbookService: CookbookServiceProtocol,
        ingredientService: IngredientServiceProtocol,
        recipeImportService: RecipeImportServiceProtocol,
        voiceTranscriptionService: VoiceTranscriptionServiceProtocol
    ) {
        self.authService = authService
        self.userService = userService
        self.onboardingService = onboardingService
        self.postService = postService
        self.storageService = storageService
        self.notificationService = notificationService
        self.exploreService = exploreService
        self.searchService = searchService
        self.cookbookService = cookbookService
        self.ingredientService = ingredientService
        self.recipeImportService = recipeImportService
        self.voiceTranscriptionService = voiceTranscriptionService
    }

    static var mock: AppServices {
        let notificationService = MockNotificationService.shared

        return AppServices(
            authService: MockAuthService(),
            userService: MockUserService(),
            onboardingService: MockOnboardingService(),
            postService: FeedService.shared,
            storageService: MockStorageService(),
            notificationService: notificationService,
            exploreService: MockExploreService(),
            searchService: MockSearchService(),
            cookbookService: MockCookbookService(),
            ingredientService: LocalIngredientService(),
            recipeImportService: MockRecipeImportService(),
            voiceTranscriptionService: MockVoiceTranscriptionService()
        )
    }

    static var firebaseReady: AppServices {
        let notificationService = FirebaseNotificationService()

        return AppServices(
            authService: FirebaseAuthService(),
            userService: FirebaseUserService(),
            onboardingService: FirebaseOnboardingService(),
            postService: FirebasePostService(notificationService: notificationService),
            storageService: FirebaseStorageService(),
            notificationService: notificationService,
            exploreService: FirebaseExploreService(),
            searchService: FirebaseSearchService(),
            cookbookService: FirebaseCookbookService(),
            ingredientService: HybridIngredientService(),
            recipeImportService: FirebaseRecipeImportService(),
            voiceTranscriptionService: FirebaseVoiceTranscriptionService()
        )
    }
}
