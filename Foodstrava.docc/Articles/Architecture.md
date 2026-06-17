# Architecture

How Foodstrava is structured and how its layers communicate.

## Overview

Foodstrava uses a protocol-oriented **MVVM** architecture layered over SwiftUI. Each layer has a single responsibility, which keeps views declarative, view models testable, and services swappable between Firebase production and mock implementations.

```
┌─────────────────────────────────────────┐
│               SwiftUI Views             │
│  (read @Published state, call methods)  │
└────────────────────┬────────────────────┘
                     │ @StateObject / @EnvironmentObject
┌────────────────────▼────────────────────┐
│              View Models                │
│  (@MainActor, @Published, async/await)  │
└────────────────────┬────────────────────┘
                     │ injected via AppServices
┌────────────────────▼────────────────────┐
│           Service Protocols             │
│  (AuthService, PostService, ...)        │
└──────────┬─────────────────┬────────────┘
           │                 │
    ┌──────▼──────┐   ┌──────▼──────┐
    │  Firebase   │   │    Mock     │
    │ (production)│   │  (preview / │
    │             │   │   testing)  │
    └─────────────┘   └─────────────┘
```

## AppState — global session state

``AppState`` is an `@Observable` object injected into the SwiftUI environment at the root of the app. It owns:

- Whether a user is signed in and which sign-in provider they used.
- The current ``User`` record and the list of user IDs they follow.
- The count of unread notifications (badge on the Notifications tab).
- Whether the session is a demo session (no Firebase calls).

``RootView`` reads `AppState` to decide which top-level experience to show:

| `AppState` condition | Shown screen |
|----------------------|-------------|
| Not signed in | ``LoginView`` |
| Signed in, onboarding not completed | ``OnboardingFlowView`` |
| Signed in, onboarding done | ``MainTabView`` |

## AppServices — dependency injection

``AppServices`` is a plain struct passed down the environment. Every screen receives the same set of service references so there is no service locator or singleton lookup.

```swift
// Production — wired to Firebase
let services = AppServices.firebaseReady

// Preview / testing — wired to in-memory mocks
let services = AppServices.mock
```

The struct carries one concrete instance for each service protocol:

- `authService: AuthServiceProtocol`
- `userService: UserServiceProtocol`
- `postService: PostServiceProtocol`
- `storageService: StorageServiceProtocol`
- `notificationService: NotificationServiceProtocol`
- `exploreService: ExploreServiceProtocol`
- `searchService: SearchServiceProtocol`
- `onboardingService: OnboardingServiceProtocol`

## View Models

All view models are `@MainActor final class` objects. They hold `@Published` properties for loading state, error messages, and domain data. Screens create them with `@StateObject` and call `async` methods directly from SwiftUI tasks.

Example lifecycle for ``FeedViewModel``:

1. View appears → calls `viewModel.loadFeed()`
2. ViewModel sets `isLoading = true`, fetches via `postService`
3. Publishes result into `posts`, clears `isLoading`
4. View re-renders reactively

## Service Protocols

Each service is defined as a Swift protocol. Firebase implementations live in `Services/Firebase/` and mock implementations in `Services/Mock/`. The protocols themselves carry no framework import, so the mock layer has zero Firebase dependency.

## Navigation

Navigation is **tab-based** at the top level (``MainTabView``) and **stack-based** within each tab via `NavigationStack`. Sheets are used for creation and editing flows.

| Tab | Root View |
|-----|-----------|
| Feed | ``FeedView`` |
| Explore | ``ExploreView`` |
| Create | ``CreatePostView`` (sheet) |
| Profile | ``ProfileView`` |
