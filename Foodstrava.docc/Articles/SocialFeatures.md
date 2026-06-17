# Social Features

Follows, likes, comments, and notifications.

## Overview

Foodstrava's social layer lets users build a personal cooking network, engage with recipes, and stay updated on activity from their network through a dedicated notifications screen.

## Following

A user can follow or unfollow any other user from:

- ``ProfileView`` — via the **Follow / Unfollow** button in ``ProfileHeaderView``.
- ``SearchView`` — directly from ``SearchUserRow`` results.
- ``NotificationsView`` — from a new-follower notification row.

Follow state is maintained in ``AppState/following`` (a `Set<String>` of user IDs) and persisted via ``UserServiceProtocol/follow(_:)`` and ``UserServiceProtocol/unfollow(_:)``.

Follower and following counts are stored on ``User`` and updated server-side as part of the follow/unfollow transaction.

## Feed filtering

``FeedViewModel`` fetches posts only from users in ``AppState/following`` via ``PostServiceProtocol/fetchFeedPosts(followingIds:)``. If the following list is empty, ``FeedView`` shows ``FeedEmptyStateView`` with a prompt to find people to follow.

## Likes

Any post can be liked or unliked by tapping the heart icon in:

- ``PostCardView`` (feed and explore grids)
- ``PostDetailView`` (detail screen)

``RecipePost/isLikedByCurrentUser`` drives the filled/outline heart state. Toggling calls ``PostServiceProtocol/toggleLike(postId:userId:)`` and updates `likeCount` optimistically in the view model before the network response.

## Comments

Comments are accessible from ``PostDetailView``.

- ``CommentRowView`` renders each ``Comment`` with the author's avatar, display name, text, and relative timestamp.
- ``CommentInputView`` is a sticky bottom bar for composing new comments.
- Comments are capped at **300 characters**; ``PostDetailViewModel`` enforces the limit and shows a character counter once the user approaches it.
- Submitting calls ``PostServiceProtocol/addComment(_:to:)`` and appends the new ``Comment`` to the local list without a full reload.

### Comment model

```swift
struct Comment: Identifiable {
    let id: String
    let authorId: String
    let authorDisplayName: String
    let authorUsername: String
    var text: String
    let createdAt: Date
}
```

## Notifications

``NotificationsView`` shows an activity feed of three event types, each rendered by ``NotificationRowView``:

| `AppNotification.NotificationType` | Description |
|-------------------------------------|-------------|
| `.follow` | Someone followed the current user |
| `.like` | Someone liked one of their posts |
| `.comment` | Someone commented on one of their posts |

Each notification carries:

- `actorId` / `actorDisplayName` — the user who performed the action.
- `targetPostId` — the post involved (nil for follows).
- `targetComment` — the comment text preview (for comment notifications).
- `isRead` — whether the user has seen it.

The tab badge on the Notifications tab reflects ``AppState/unreadNotificationCount``. Opening ``NotificationsView`` calls ``NotificationsViewModel/markAllRead()``, which clears the badge.
