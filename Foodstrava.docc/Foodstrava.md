# ``Foodstrava``

A social recipe-sharing platform where you can collect, share, and discover what you cook.

@Metadata {
    @DisplayName("Foodstrava")
}

## Overview

Foodstrava (shipped as **Munchii**) is a SwiftUI iOS application that lets people share their home cooking with a community of food enthusiasts. The app combines a social feed, recipe discovery, and a thoughtful creation flow into a quiet, recipe-first experience.

### What users can do

- **Create recipes** — Compose posts with a title, up to 5 photos, a free-form ingredient list, and preparation steps.
- **Browse a personalized feed** — See recipes from people you follow in reverse-chronological order.
- **Discover new recipes** — Explore trending and recently shared recipes from the whole community.
- **Follow other cooks** — Build a network and filter the feed to people you care about.
- **Engage with posts** — Like recipes and leave comments on any post.
- **Search** — Find recipes by content or find people by name.
- **Get notified** — Receive activity notifications for new followers, likes, and comments.

### Authentication modes

The app supports three sign-in paths managed by ``AppState``:

| Mode | Description |
|------|-------------|
| Sign in with Apple | First-class Apple identity integration |
| Sign in with Google | OAuth via Firebase Authentication |
| Demo mode | Fully local, mock-data session for testing and evaluation |

### Architecture at a glance

Foodstrava follows a layered **MVVM** architecture:

```
Views  →  ViewModels  →  Service Protocols  →  Firebase / Mock implementations
                   ↑
              AppState (global auth & session state)
```

All services are injected through ``AppServices``, making every screen independently testable and previewable via ``AppServices/mock``.

## Topics

### Guides

- <doc:Architecture>
- <doc:RecipeCreation>
- <doc:SocialFeatures>
- <doc:Onboarding>
- <doc:DesignSystem>

### App Entry & Navigation

- ``RootView``
- ``MainTabView``
- ``AppState``
- ``AppServices``

### Authentication

- ``LoginView``
- ``AuthSession``

### Onboarding

- ``OnboardingFlowView``
- ``OnboardingAnswers``

### Feed

- ``FeedView``
- ``FeedViewModel``
- ``PostDetailView``
- ``PostDetailViewModel``

### Explore & Discovery

- ``ExploreView``
- ``ExploreViewModel``

### Create a Recipe Post

- ``CreatePostView``
- ``CreatePostViewModel``
- ``RecipePost``
- ``Ingredient``
- ``SelectedRecipeImage``
- ``RecipeImageTheme``

### Search

- ``SearchView``
- ``SearchViewModel``
- ``SearchResultsView``

### User Profiles

- ``ProfileView``
- ``ProfileViewModel``
- ``EditProfileView``
- ``EditProfileViewModel``
- ``UserSearchView``
- ``UserSearchViewModel``
- ``User``

### Notifications

- ``NotificationsView``
- ``NotificationsViewModel``
- ``AppNotification``

### Service Layer

- ``AuthServiceProtocol``
- ``UserServiceProtocol``
- ``PostServiceProtocol``
- ``StorageServiceProtocol``
- ``NotificationServiceProtocol``
- ``ExploreServiceProtocol``
- ``SearchServiceProtocol``
- ``OnboardingServiceProtocol``

### Reusable Components

- ``PostCardView``
- ``AvatarView``
- ``IngredientChipView``
- ``CommentRowView``
- ``CommentInputView``
- ``ProfileHeaderView``
- ``NotificationRowView``
- ``RemoteRecipeImageView``
- ``ImagePlaceholderView``
- ``EmptyStateView``

### Design System

- ``AppColors``
- ``AppTypography``
- ``AppSpacing``
- ``AppRadii``
- ``AppButtonStyle``
- ``AppCardStyle``
