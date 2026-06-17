import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            ExploreView(
                viewModel: ExploreViewModel(
                    postService: activePostService,
                    cookbookService: activeCookbookService,
                    currentUser: appState.currentUser,
                    currentUserID: appState.currentUser?.id,
                    followingUserIDs: appState.followingUserIDs
                )
            )
                .tag(AppTab.explore)
                .tabItem {
                    Label(strings.tabExplore, systemImage: "magnifyingglass")
                }

            CreateRecipeView(
                manualCreateViewModel: CreatePostViewModel(
                    ingredientService: activeIngredientService,
                    postService: activePostService,
                    storageService: activeStorageService
                ),
                importViewModel: RecipePhotoImportViewModel(
                    recipeImportService: activeRecipeImportService
                )
            )
                .tag(AppTab.create)
                .tabItem {
                    Label(strings.tabCreate, systemImage: "plus.circle")
                }

            CookbookView(
                viewModel: CookbookViewModel(
                    cookbookService: activeCookbookService,
                    postService: activePostService
                )
            )
                .environmentObject(appState)
                .environmentObject(services)
                .tag(AppTab.cookbook)
                .tabItem {
                    Label(strings.tabCookbook, systemImage: "book.closed")
                }
        }
        .tint(AppColors.primary)
        .toolbarBackground(Color.white, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeStorageService: StorageServiceProtocol {
        appState.isDemoSession ? MockStorageService() : services.storageService
    }

    private var activeIngredientService: IngredientServiceProtocol {
        appState.isDemoSession ? LocalIngredientService() : services.ingredientService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }

    private var activeRecipeImportService: RecipeImportServiceProtocol {
        appState.isDemoSession ? MockRecipeImportService() : services.recipeImportService
    }

}

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
            .environmentObject(AppState())
            .environmentObject(AppServices.mock)
    }
}
