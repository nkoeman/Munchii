import SwiftUI

struct PlaceholderImagePickerView: View {
    let availableImageIdentifiers: [String]
    let selectedImageIdentifiers: [String]
    let maxSelection: Int
    let onToggle: (String) -> Void
    let onRemove: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            if selectedImageIdentifiers.isEmpty {
                emptySelection
            } else {
                selectedImages
            }

            availableImages
        }
    }

    private var emptySelection: some View {
        VStack(spacing: AppSpacing.sm) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 26, weight: .regular))
                .foregroundStyle(AppColors.primary)

            Text("Choose up to \(maxSelection) placeholder images")
                .appText(AppTypography.bodyEmphasis)

            Text("Temporary visuals for this local prototype.")
                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
        .background(AppColors.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
    }

    private var selectedImages: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Selected")
                .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(selectedImageIdentifiers, id: \.self) { identifier in
                        ZStack(alignment: .topTrailing) {
                            ImagePlaceholderView(
                                theme: RecipeImageTheme.placeholder(for: identifier),
                                height: 92
                            )
                            .frame(width: 104)

                            Button {
                                onRemove(identifier)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(AppColors.textPrimary)
                                    .frame(width: 28, height: 28)
                                    .background(AppColors.background.opacity(0.9))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .padding(6)
                            .accessibilityLabel("Remove image")
                        }
                    }
                }
            }
        }
    }

    private var availableImages: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Image mood")
                .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: AppSpacing.sm),
                    GridItem(.flexible(), spacing: AppSpacing.sm)
                ],
                spacing: AppSpacing.sm
            ) {
                ForEach(availableImageIdentifiers, id: \.self) { identifier in
                    imageChoice(identifier)
                }
            }
        }
    }

    private func imageChoice(_ identifier: String) -> some View {
        let isSelected = selectedImageIdentifiers.contains(identifier)
        let isDisabled = !isSelected && selectedImageIdentifiers.count >= maxSelection

        return Button {
            onToggle(identifier)
        } label: {
            ZStack(alignment: .topTrailing) {
                ImagePlaceholderView(
                    theme: RecipeImageTheme.placeholder(for: identifier),
                    height: 106
                )
                .opacity(isDisabled ? 0.45 : 1)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(isSelected ? AppColors.primary : AppColors.textSecondary.opacity(0.7))
                    .padding(AppSpacing.xs)
            }
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
                    .stroke(isSelected ? AppColors.primary.opacity(0.75) : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(isSelected ? "Remove \(identifier) image" : "Add \(identifier) image")
    }
}

struct PlaceholderImagePickerView_Previews: PreviewProvider {
    static var previews: some View {
        PlaceholderImagePickerView(
            availableImageIdentifiers: RecipeImageTheme.allCases.map(\.rawValue),
            selectedImageIdentifiers: ["garden", "citrus"],
            maxSelection: 5,
            onToggle: { _ in },
            onRemove: { _ in }
        )
        .padding()
        .background(AppColors.background)
    }
}
