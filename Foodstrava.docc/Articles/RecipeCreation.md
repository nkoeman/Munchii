# Creating a Recipe Post

How the recipe creation flow works end-to-end.

## Overview

A recipe post consists of a **title**, up to **5 photos**, a free-form **ingredient list**, and one or more **preparation steps**. The creation flow is a single-screen form managed by ``CreatePostViewModel``.

## The creation form

``CreatePostView`` presents a vertically scrolling form divided into sections:

1. **Title** — Required. Plain text field.
2. **Photos** — At least one image is required. Up to 5 can be attached using ``PhotoAttachmentPickerView``. Each selected image is wrapped in ``SelectedRecipeImage``.
3. **Ingredients** — At least one ingredient is required. The user types a name and optionally an amount; each entry becomes an ``Ingredient`` struct and is displayed as a ``RemovableIngredientChipView``. Autocompletion suggestions are drawn from `IngredientService.knownIngredients` (32 common ingredients).
4. **Steps** — Optional free-text description of the preparation process.

## Validation

Validation runs when the user taps **Publish**. ``CreatePostViewModel`` checks:

| Rule | Error shown |
|------|-------------|
| Title is blank | "Please add a title." |
| No image attached | "Please add at least one photo." |
| No ingredient added | "Please add at least one ingredient." |

Errors are displayed by ``ValidationMessageView`` inline in the form.

## Image handling

Selected images are compressed before upload:

- Resized to a maximum of **1600 × 1600 px**, preserving aspect ratio.
- Encoded as **JPEG** at **0.8** quality.
- Uploaded to Firebase Cloud Storage via ``StorageServiceProtocol/uploadImage(_:path:)``.

Each post stores the remote URL for each photo. If no URL is available (mock mode or upload failure), the post falls back to a ``RecipeImageTheme`` placeholder selected at random from 8 themed illustrations.

## Publishing

When the user taps **Publish**, ``CreatePostViewModel/publish()`` executes the following steps:

1. Validate the form (see above).
2. Upload each compressed image and collect the resulting URLs.
3. Call ``PostServiceProtocol/createPost(_:)`` with the assembled ``RecipePost``.
4. On success, dismiss the sheet and post a `RecipePost.didPublish` notification so ``FeedView`` reloads.

## RecipePost model

```swift
struct RecipePost: Identifiable, Hashable {
    let id: String
    let authorId: String
    let authorDisplayName: String
    let authorUsername: String
    var title: String
    var ingredients: [Ingredient]
    var steps: String
    var imageURLs: [String]
    var imagePlaceholderTheme: RecipeImageTheme
    var likeCount: Int
    var commentCount: Int
    var isLikedByCurrentUser: Bool
    let createdAt: Date
}
```

## Ingredient model

```swift
struct Ingredient: Identifiable, Hashable {
    let id: String
    var name: String
    var amount: String?
}
```
