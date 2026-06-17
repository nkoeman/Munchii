import SwiftUI

struct CookbookView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var viewModel: CookbookViewModel
    @State private var selectedPost: RecipePost?
    @State private var selectedMenu: CookbookMenu?
    @State private var selectedRecipeForMenu: RecipePost?
    @State private var isShowingCreateMenuSheet = false
    @State private var isShowingPostDetail = false
    @State private var isShowingMenuDetail = false
    @State private var menuNameDraft = ""
    private let cookbookGridColumns = [
        GridItem(.flexible(), spacing: AppRecipeCardLayout.gridSpacing),
        GridItem(.flexible(), spacing: AppRecipeCardLayout.gridSpacing)
    ]

    init(viewModel: CookbookViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? CookbookViewModel())
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppLayout.cookbookSectionSpacing) {
                        headerBar

                        if let errorMessage = viewModel.errorMessage, !viewModel.isLoading {
                            ValidationMessageView(message: errorMessage)
                        }

                        if let statusMessage = viewModel.statusMessage, !viewModel.isLoading {
                            ValidationMessageView(message: statusMessage, isSuccess: true)
                        }

                        menusSection

                        cookbookSection(
                            title: strings.cookbookMyRecipesTitle,
                            caption: strings.cookbookMyRecipesSubtitle,
                            posts: viewModel.myRecipes,
                            emptyTitle: strings.cookbookMyRecipesEmptyTitle,
                            emptyMessage: strings.cookbookMyRecipesEmptyMessage
                        )

                        cookbookSection(
                            title: strings.cookbookSavedRecipesTitle,
                            caption: strings.cookbookSavedRecipesSubtitle,
                            posts: viewModel.savedRecipes,
                            emptyTitle: strings.cookbookSavedRecipesEmptyTitle,
                            emptyMessage: strings.cookbookSavedRecipesEmptyMessage
                        )
                    }
                    .padding(.horizontal, AppSpacing.pageHorizontal)
                    .padding(.top, AppLayout.cookbookTopPadding)
                    .padding(.bottom, AppLayout.cookbookBottomPadding)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $isShowingPostDetail) {
                if let selectedPost {
                    PostDetailView(
                        viewModel: viewModel.makePostDetailViewModel(
                            for: selectedPost,
                            currentUser: appState.currentUser
                        )
                    )
                }
            }
            .navigationDestination(isPresented: $isShowingMenuDetail) {
                if let selectedMenu {
                    MenuDetailView(
                        viewModel: viewModel.makeMenuDetailViewModel(for: selectedMenu)
                    )
                }
            }
            .task {
                viewModel.updateLanguage(appState.selectedLanguage)
                await viewModel.loadCookbook(for: appState.currentUser?.id)
            }
            .onAppear {
                Task {
                    await viewModel.loadCookbook(for: appState.currentUser?.id)
                }
            }
            .onReceive(appState.$currentUser) { currentUser in
                Task {
                    await viewModel.loadCookbook(for: currentUser?.id)
                }
            }
            .onReceive(appState.$selectedTab) { selectedTab in
                guard selectedTab == .cookbook else { return }
                Task {
                    await viewModel.loadCookbook(for: appState.currentUser?.id)
                }
            }
            .onReceive(appState.$selectedLanguage) { language in
                viewModel.updateLanguage(language)
            }
            .sheet(isPresented: $isShowingCreateMenuSheet) {
                MenuEditorSheet(
                    title: strings.newMenu,
                    actionTitle: strings.genericCreate,
                    name: $menuNameDraft,
                    errorMessage: viewModel.errorMessage
                ) {
                    Task {
                        let didCreate = await viewModel.createMenu(
                            named: menuNameDraft,
                            userID: appState.currentUser?.id
                        )

                        if didCreate {
                            menuNameDraft = ""
                            isShowingCreateMenuSheet = false
                        }
                    }
                }
                .environmentObject(appState)
            }
            .sheet(item: $selectedRecipeForMenu) { post in
                AddToMenuSheet(
                    post: post,
                    menus: viewModel.menus,
                    language: appState.selectedLanguage,
                    errorMessage: viewModel.errorMessage,
                    onCreateMenu: {
                        selectedRecipeForMenu = nil
                        viewModel.clearTransientMessages()
                        isShowingCreateMenuSheet = true
                    },
                    onAddToMenu: { menu in
                        let didFinish = await viewModel.addRecipe(
                            post,
                            toMenu: menu,
                            userID: appState.currentUser?.id
                        )

                        if didFinish {
                            selectedRecipeForMenu = nil
                        }
                    }
                )
                .environmentObject(appState)
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: AppSpacing.md) {
            NavigationLink {
                SearchView(
                    viewModel: SearchViewModel(
                        searchService: activeSearchService,
                        postService: activePostService,
                        cookbookService: activeCookbookService
                    )
                )
                .environmentObject(appState)
                .environmentObject(services)
            } label: {
                MainHeaderButton(symbol: "magnifyingglass")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(strings.exploreSearchLabel)

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                NavigationLink {
                    NotificationsView(
                        viewModel: NotificationsViewModel(
                            notificationService: activeNotificationService
                        )
                    )
                    .environmentObject(appState)
                } label: {
                    ZStack(alignment: .topTrailing) {
                        MainHeaderButton(symbol: "bell")

                        if appState.unreadNotificationCount > 0 {
                            Circle()
                                .fill(AppColors.accentRed)
                                .frame(width: 8, height: 8)
                                .offset(x: 3, y: -3)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.exploreNotificationsLabel)
                .accessibilityValue(appState.unreadNotificationCount > 0 ? strings.unreadNotifications(appState.unreadNotificationCount) : strings.noUnreadNotifications)

                NavigationLink {
                    profileDestination
                } label: {
                    MainHeaderProfileButton(user: appState.currentUser)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strings.genericProfile)
            }
        }
    }

    private var menusSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.sm) {
                VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                    Text(strings.cookbookMenusTitle)
                        .appText(AppTypography.sectionTitle)

                    Text(strings.cookbookMenusSubtitle)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
                }

                Spacer(minLength: 0)

                Button(strings.newMenu) {
                    viewModel.clearTransientMessages()
                    menuNameDraft = ""
                    isShowingCreateMenuSheet = true
                }
                .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)
                .frame(minHeight: 44)
            }

            if viewModel.isLoading {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.sm) {
                        ForEach(0..<2, id: \.self) { _ in
                            AppCard {
                                RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                                    .fill(AppColors.elevatedSurface)
                                    .frame(width: 188, height: 120)
                                    .redacted(reason: .placeholder)
                            }
                            .frame(width: 188)
                        }
                    }
                }
            } else if viewModel.menus.isEmpty {
                EmptyStateView(
                    systemImage: "menucard",
                    title: strings.cookbookMenusEmptyTitle,
                    message: strings.cookbookMenusEmptyMessage
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpacing.sm) {
                        ForEach(viewModel.menus) { menu in
                            Button {
                                selectedMenu = menu
                                isShowingMenuDetail = true
                            } label: {
                                MenuCardView(menu: menu, language: appState.selectedLanguage)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, AppSpacing.xxs)
                }
            }
        }
    }

    @ViewBuilder
    private func cookbookSection(
        title: String,
        caption: String,
        posts: [RecipePost],
        emptyTitle: String,
        emptyMessage: String
    ) -> some View {
        VStack(alignment: .leading, spacing: AppLayout.cookbookSectionHeaderSpacing) {
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(title)
                    .appText(AppTypography.sectionTitle)

                Text(caption)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
            }

            if viewModel.isLoading {
                LazyVGrid(columns: cookbookGridColumns, spacing: AppRecipeCardLayout.gridSpacing) {
                    ForEach(0..<4, id: \.self) { _ in
                        cookbookLoadingCard
                    }
                }
            } else if posts.isEmpty {
                EmptyStateView(
                    systemImage: "book.closed",
                    title: emptyTitle,
                    message: emptyMessage
                )
            } else {
                LazyVGrid(columns: cookbookGridColumns, spacing: AppRecipeCardLayout.gridSpacing) {
                    ForEach(posts) { post in
                        Button {
                            selectedPost = post
                            isShowingPostDetail = true
                        } label: {
                            CookbookRecipeCardView(post: post)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(strings.addToMenu) {
                                viewModel.clearTransientMessages()
                                selectedRecipeForMenu = post
                            }
                        }
                    }
                }
            }
        }
    }

    private var cookbookLoadingCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 0, style: .continuous)
                .fill(AppColors.elevatedSurface)
                .aspectRatio(1, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .frame(height: AppRecipeCardLayout.imageHeight)

            VStack(alignment: .leading, spacing: AppRecipeCardLayout.textSpacing) {
                RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
                    .fill(AppColors.elevatedSurface)
                    .frame(height: 16)

                RoundedRectangle(cornerRadius: AppRadii.small, style: .continuous)
                    .fill(AppColors.elevatedSurface)
                    .frame(width: 72, height: 12)
            }
            .redacted(reason: .placeholder)
            .padding(.horizontal, AppRecipeCardLayout.horizontalPadding)
            .padding(.top, AppRecipeCardLayout.topPadding)
            .padding(.bottom, AppRecipeCardLayout.bottomPadding)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: AppRecipeCardLayout.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRecipeCardLayout.cardCornerRadius, style: .continuous)
                .stroke(AppColors.divider, lineWidth: 1)
        }
    }

    private var profileDestination: some View {
        ProfileView(
            viewModel: ProfileViewModel(
                postService: activePostService,
                cookbookService: activeCookbookService,
                storageService: activeStorageService,
                userService: activeUserService,
                currentUser: appState.currentUser,
                currentUserID: appState.currentUser?.id
            )
        )
        .environmentObject(appState)
    }

    private var activePostService: PostServiceProtocol {
        appState.isDemoSession ? FeedService.shared : services.postService
    }

    private var activeSearchService: SearchServiceProtocol {
        appState.isDemoSession ? MockSearchService() : services.searchService
    }

    private var activeNotificationService: NotificationServiceProtocol {
        appState.isDemoSession ? MockNotificationService.shared : services.notificationService
    }

    private var activeStorageService: StorageServiceProtocol {
        appState.isDemoSession ? MockStorageService() : services.storageService
    }

    private var activeUserService: UserServiceProtocol {
        appState.isDemoSession ? MockUserService() : services.userService
    }

    private var activeCookbookService: CookbookServiceProtocol {
        appState.isDemoSession ? MockCookbookService() : services.cookbookService
    }
    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }
}

struct CookbookView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            CookbookView(viewModel: .previewLoaded)
                .previewDisplayName("Loaded")

            CookbookView(viewModel: .previewEmpty)
                .previewDisplayName("Empty")

            CookbookView(viewModel: .previewLoading)
                .previewDisplayName("Loading")
        }
        .environmentObject(AppState.previewOnboarded)
        .environmentObject(AppServices.mock)
    }
}

private struct MenuCardView: View {
    let menu: CookbookMenu
    let language: AppLanguage

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Image(systemName: "menucard")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(AppColors.primary)

                    Spacer(minLength: 0)
                }

                Spacer(minLength: 0)

                Text(menu.name)
                    .appText(AppTypography.bodyEmphasis)
                    .lineLimit(2)

                Text(strings.menuRecipeCount(menu.recipeCount))
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
            }
            .frame(width: 188)
            .frame(minHeight: 120, alignment: .leading)
        }
        .accessibilityLabel(menu.name)
        .accessibilityValue(strings.menuRecipeCount(menu.recipeCount))
    }

    private var strings: AppStrings {
        AppStrings(language: language)
    }
}

private struct AddToMenuSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState

    let post: RecipePost
    let menus: [CookbookMenu]
    let language: AppLanguage
    let errorMessage: String?
    let onCreateMenu: () -> Void
    let onAddToMenu: (CookbookMenu) async -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: AppSpacing.md) {
                        AppCard {
                            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                                Text(post.recipeTitle)
                                    .appText(AppTypography.bodyEmphasis)

                                Text(post.author.displayName)
                                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                            }
                        }

                        if let errorMessage {
                            ValidationMessageView(message: errorMessage)
                        }

                        if menus.isEmpty {
                            EmptyStateView(
                                systemImage: "menucard",
                                title: strings.cookbookMenusEmptyTitle,
                                message: strings.cookbookMenusEmptyMessage
                            )
                        } else {
                            VStack(spacing: AppSpacing.sm) {
                                ForEach(menus) { menu in
                                    Button {
                                        Task {
                                            await onAddToMenu(menu)
                                        }
                                    } label: {
                                        AppCard(padding: AppSpacing.md) {
                                            HStack(spacing: AppSpacing.md) {
                                                Image(systemName: "menucard")
                                                    .font(.system(size: 16, weight: .medium))
                                                    .foregroundStyle(AppColors.primary)

                                                VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                                                    Text(menu.name)
                                                        .appText(AppTypography.bodyEmphasis)

                                                    Text(strings.menuRecipeCount(menu.recipeCount))
                                                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                                                }

                                                Spacer(minLength: 0)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, AppSpacing.pageHorizontal)
                    .padding(.vertical, AppSpacing.pageVertical)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(strings.genericCancel) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .principal) {
                    Text(strings.addToMenu)
                        .appText(AppTypography.sectionTitle)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(strings.newMenu) {
                        dismiss()
                        onCreateMenu()
                    }
                }
            }
        }
    }

    private var strings: AppStrings {
        AppStrings(language: language)
    }
}
