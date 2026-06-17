# Design System

Tokens and styles that give Foodstrava a consistent visual identity.

## Overview

All visual decisions — colours, typography, spacing, shape, and component styles — are centralised in the `DesignSystem/` folder. Views consume tokens rather than hard-coded values, making global visual changes a one-file edit.

## Colours — `AppColors`

The palette is calm and food-forward, built around an off-white background with a muted green primary and clay accent.

| Token | Hex | Usage |
|-------|-----|-------|
| `background` | `#F7F5F2` | App-wide background |
| `surface` | `#FFFFFF` | Cards, sheets |
| `surfaceSecondary` | `#EFEDE9` | Grouped backgrounds, chips |
| `primary` | `#6B8F71` | Buttons, active icons, links |
| `accent` | `#C97A5A` | Highlights, destructive-light |
| `textPrimary` | `#2E2E2E` | Body text, titles |
| `textSecondary` | `#6E6A64` | Captions, placeholders |
| `divider` | `#E2DED9` | Separators |

Eight additional theme accent colours are assigned to ``RecipeImageTheme`` variants (garden, hearth, citrus, grain, berry, broth, pastry, market), used as tints in ``ImagePlaceholderView``.

## Typography — `AppTypography`

All text styles are defined as `Font` values with consistent size/weight pairings:

| Style | Usage |
|-------|-------|
| `largeTitle` | Screen titles |
| `sectionTitle` | Section headers |
| `cardTitle` | Post card titles |
| `body` | Primary body copy |
| `bodyBold` | Emphasis within body |
| `caption` | Metadata, timestamps |
| `captionBold` | Labels, counts |
| `footnote` | Legal / helper text |

## Spacing — `AppSpacing`

A t-shirt size scale in points:

| Token | Value |
|-------|-------|
| `xs` | 4 |
| `sm` | 8 |
| `md` | 16 |
| `lg` | 24 |
| `xl` | 32 |
| `xxl` | 48 |

## Corner Radii — `AppRadii`

| Token | Value | Usage |
|-------|-------|-------|
| `sm` | 6 | Chips, small elements |
| `md` | 12 | Cards |
| `lg` | 16 | Sheets, large cards |
| `full` | 9999 | Pill/circle shapes |

## Component Styles

Reusable `ButtonStyle`, `ViewModifier`, and `TextFieldStyle` types keep button, card, and input appearances consistent:

- ``AppButtonStyle`` — primary (filled green) and secondary (outlined) variants.
- ``AppCardStyle`` — white surface, `md` radius, subtle shadow.
- ``AppTextFieldStyle`` — rounded rectangle, secondary surface background.

Apply them with SwiftUI modifiers:

```swift
Button("Publish") { publish() }
    .buttonStyle(AppButtonStyle(.primary))

TextField("Title", text: $title)
    .textFieldStyle(AppTextFieldStyle())
```
