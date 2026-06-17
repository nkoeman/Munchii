import AVFoundation
import PhotosUI
import SwiftUI

struct PhotoAttachmentPickerView: View {
    let selectedImages: [SelectedRecipeImage]
    let remainingSlots: Int
    let maxSelection: Int
    var language: AppLanguage = .english
    let onAddImageData: ([Data]) -> Void
    let onRemove: (SelectedRecipeImage) -> Void
    let onMessage: (String) -> Void

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var isShowingSourceDialog = false
    @State private var isShowingLibraryPicker = false
    @State private var isShowingCamera = false

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            if selectedImages.isEmpty {
                emptySelection
            } else {
                selectedImageStrip
            }
        }
        .onChange(of: pickerItems) { items in
            loadImages(from: items)
        }
        .confirmationDialog(
            strings.photoSourceTitle,
            isPresented: $isShowingSourceDialog,
            titleVisibility: .visible
        ) {
            Button(strings.takePhoto) {
                openCamera()
            }

            Button(strings.chooseFromLibrary) {
                openLibrary()
            }

            Button(strings.genericCancel, role: .cancel) {}
        }
        .photosPicker(
            isPresented: $isShowingLibraryPicker,
            selection: $pickerItems,
            maxSelectionCount: remainingSlots,
            matching: .images,
            photoLibrary: .shared()
        )
        .sheet(isPresented: $isShowingCamera) {
            CameraPickerView(
                onImagePicked: handleCapturedImage,
                onCancel: {
                    isShowingCamera = false
                }
            )
            .ignoresSafeArea()
        }
    }

    private var emptySelection: some View {
        Button {
            presentSourceChoice()
        } label: {
            VStack(spacing: AppSpacing.sm) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(AppColors.primary)

                Text(strings.addFoodPhotography)
                    .appText(AppTypography.bodyEmphasis)

                Text(strings.localizedPhotoLimit(maxSelection))
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 158)
            .padding(AppSpacing.md)
            .background(AppColors.elevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadii.image, style: .continuous)
                    .stroke(AppColors.divider.opacity(0.7), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(strings.addFoodPhotography)
        .accessibilityHint(strings.localizedPhotoHint(remainingSlots))
    }

    private var selectedImageStrip: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            HStack(alignment: .center, spacing: AppSpacing.sm) {
                Text(strings.localizedSelectedPhotos)
                    .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)

                Spacer()

                if remainingSlots > 0 {
                    Button {
                        presentSourceChoice()
                    } label: {
                        HStack(spacing: AppSpacing.xs) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .semibold))

                            Text(strings.addFoodPhotography)
                                .appText(AppTypography.captionEmphasis, color: AppColors.textSecondary, lineSpacing: 1)
                        }
                        .padding(.horizontal, AppSpacing.sm)
                        .frame(minHeight: 44)
                        .background(AppColors.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadii.small, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(strings.addFoodPhotography)
                    .accessibilityHint(strings.localizedMorePhotoHint(remainingSlots))
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(selectedImages) { selectedImage in
                        selectedImagePreview(selectedImage)
                    }

                    if remainingSlots == 0 {
                        Text(strings.localizedMaxPhotos(maxSelection))
                            .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                            .frame(width: 136, height: 104, alignment: .center)
                            .background(AppColors.elevatedSurface.opacity(0.55))
                            .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))
                    }
                }
            }
        }
    }

    private func selectedImagePreview(_ selectedImage: SelectedRecipeImage) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: selectedImage.image)
                .resizable()
                .scaledToFill()
                .frame(width: 112, height: 104)
                .clipShape(RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous))

            Button {
                onRemove(selectedImage)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppColors.textPrimary)
                    .frame(width: 28, height: 28)
                    .background(AppColors.background.opacity(0.94))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(6)
            .accessibilityLabel(strings.removePhoto)
        }
    }

    private var strings: PhotoPickerStrings {
        PhotoPickerStrings(language: language)
    }

    private func loadImages(from items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }

        Task {
            var loadedData: [Data] = []

            for item in items.prefix(remainingSlots) {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    loadedData.append(data)
                }
            }

            await MainActor.run {
                onAddImageData(loadedData)
                pickerItems = []
            }
        }
    }

    private func presentSourceChoice() {
        guard remainingSlots > 0 else {
            onMessage(strings.localizedMaxPhotos(maxSelection))
            return
        }

        isShowingSourceDialog = true
    }

    private func openLibrary() {
        guard remainingSlots > 0 else {
            onMessage(strings.localizedMaxPhotos(maxSelection))
            return
        }

        isShowingLibraryPicker = true
    }

    private func openCamera() {
        guard remainingSlots > 0 else {
            onMessage(strings.localizedMaxPhotos(maxSelection))
            return
        }

        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            onMessage(strings.cameraUnavailableMessage)
            return
        }

        let authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

        switch authorizationStatus {
        case .authorized:
            isShowingCamera = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        isShowingCamera = true
                    } else {
                        onMessage(strings.cameraPermissionDeniedMessage)
                    }
                }
            }
        case .denied, .restricted:
            onMessage(strings.cameraPermissionDeniedMessage)
        @unknown default:
            onMessage(strings.cameraUnavailableMessage)
        }
    }

    private func handleCapturedImage(_ image: UIImage) {
        isShowingCamera = false

        guard remainingSlots > 0 else {
            onMessage(strings.localizedMaxPhotos(maxSelection))
            return
        }

        if let data = image.jpegData(compressionQuality: 0.92) {
            onAddImageData([data])
        } else {
            onMessage(strings.cameraCaptureErrorMessage)
        }
    }
}

private struct PhotoPickerStrings {
    let language: AppLanguage

    var genericCancel: String {
        switch language {
        case .english: return "Cancel"
        case .dutch: return "Annuleren"
        }
    }

    var addFoodPhotography: String {
        switch language {
        case .english: return "Add food photography"
        case .dutch: return "Voeg foodfotografie toe"
        }
    }

    var photoSourceTitle: String {
        addFoodPhotography
    }

    var takePhoto: String {
        switch language {
        case .english: return "Take Photo"
        case .dutch: return "Maak foto"
        }
    }

    var chooseFromLibrary: String {
        switch language {
        case .english: return "Choose from Library"
        case .dutch: return "Kies uit bibliotheek"
        }
    }

    var removePhoto: String {
        switch language {
        case .english: return "Remove photo"
        case .dutch: return "Verwijder foto"
        }
    }

    var localizedSelectedPhotos: String {
        switch language {
        case .english: return "Selected Photos"
        case .dutch: return "Geselecteerde foto's"
        }
    }

    func localizedPhotoLimit(_ maxSelection: Int) -> String {
        switch language {
        case .english: return "Choose up to \(maxSelection) photos from your library or camera."
        case .dutch: return "Kies maximaal \(maxSelection) foto's uit je bibliotheek of camera."
        }
    }

    func localizedPhotoHint(_ remainingSlots: Int) -> String {
        switch language {
        case .english: return "Choose up to \(remainingSlots) photos"
        case .dutch: return "Kies maximaal \(remainingSlots) foto's"
        }
    }

    func localizedMorePhotoHint(_ remainingSlots: Int) -> String {
        switch language {
        case .english: return "Choose up to \(remainingSlots) more photos"
        case .dutch: return "Kies maximaal \(remainingSlots) extra foto's"
        }
    }

    func localizedMaxPhotos(_ maxSelection: Int) -> String {
        switch language {
        case .english: return "You can attach up to \(maxSelection) photos."
        case .dutch: return "Je kunt maximaal \(maxSelection) foto's toevoegen."
        }
    }

    var cameraUnavailableMessage: String {
        switch language {
        case .english: return "Camera isn't available on this device right now."
        case .dutch: return "De camera is op dit apparaat nu niet beschikbaar."
        }
    }

    var cameraPermissionDeniedMessage: String {
        switch language {
        case .english: return "Allow camera access to take a photo."
        case .dutch: return "Sta cameratoegang toe om een foto te maken."
        }
    }

    var cameraCaptureErrorMessage: String {
        switch language {
        case .english: return "We couldn't use that photo. Please try again."
        case .dutch: return "We konden die foto niet gebruiken. Probeer het opnieuw."
        }
    }
}

struct PhotoAttachmentPickerView_Previews: PreviewProvider {
    static var previews: some View {
        PhotoAttachmentPickerView(
            selectedImages: [],
            remainingSlots: 5,
            maxSelection: 5,
            onAddImageData: { _ in },
            onRemove: { _ in },
            onMessage: { _ in }
        )
        .padding()
        .background(AppColors.background)
    }
}
