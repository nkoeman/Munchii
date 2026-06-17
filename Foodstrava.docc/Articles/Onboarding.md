# Onboarding

How new users are introduced to Foodstrava and their preferences collected.

## Overview

After a user signs in for the first time, ``RootView`` routes them to ``OnboardingFlowView`` instead of the main app. Onboarding collects three preference signals used to personalise the experience and completes by writing an ``OnboardingAnswers`` record via ``OnboardingServiceProtocol``.

## Flow

The onboarding is a **3-step linear flow** managed by a single `currentStep` integer. Each step occupies the full screen, and a progress bar at the top reflects how far along the user is.

| Step | Question | Stored in |
|------|----------|-----------|
| 1 | What's your favourite cuisine? | `OnboardingAnswers/favoriteCuisine` |
| 2 | How would you describe your cooking level? | `OnboardingAnswers/cookingLevel` |
| 3 | How would you describe your kitchen style? | `OnboardingAnswers/kitchenStyle` |

Each step presents a set of ``SelectableOptionButton`` tiles. The user taps one to select it; tapping again deselects it. Only one answer per step is stored, so selecting a new tile replaces the previous selection.

## Navigation

- **Back arrow** — returns to the previous step (disabled on step 1).
- **Continue / Get started** — advances to the next step. The final step button reads "Get started" and triggers completion.

The user cannot skip onboarding; they must select an answer on each step before continuing.

## Completion

When the user taps "Get started" on step 3:

1. ``OnboardingFlowView`` calls `appState.completeOnboarding(answers:)`.
2. ``AppState`` calls ``OnboardingServiceProtocol/saveAnswers(_:for:)`` to persist the selection.
3. ``AppState/hasCompletedOnboarding`` flips to `true`.
4. ``RootView`` observes the change and transitions to ``MainTabView``.

## OnboardingAnswers model

```swift
struct OnboardingAnswers {
    var favoriteCuisine: String?
    var cookingLevel: String?
    var kitchenStyle: String?
}
```
