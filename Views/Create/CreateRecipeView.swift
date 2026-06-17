import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

struct CreateRecipeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var services: AppServices
    @StateObject private var importViewModel: RecipePhotoImportViewModel
    @StateObject private var manualCreateViewModel: CreatePostViewModel
    @State private var selectedLibraryItem: PhotosPickerItem?
    @State private var isShowingLibraryPicker = false
    @State private var isShowingCamera = false
    @State private var isShowingSourceDialog = false
    @State private var isShowingImportedReview = false
    @State private var createPath: [CreateFlowDestination] = []
    @State private var pendingImportedDraft: ImportedRecipeDraft?
    @State private var isShowingDraftReplacementConfirmation = false

    init(
        manualCreateViewModel: CreatePostViewModel,
        importViewModel: RecipePhotoImportViewModel
    ) {
        _manualCreateViewModel = StateObject(wrappedValue: manualCreateViewModel)
        _importViewModel = StateObject(wrappedValue: importViewModel)
    }

    var body: some View {
        NavigationStack(path: $createPath) {
            ZStack {
                AppColors.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: AppSpacing.xl) {
                        topBar
                        heroSection
                        scanRecipeCard
                        recordWithVoiceCard
                        writeManuallyCard

                        if importViewModel.isProcessing {
                            recognizingStateCard
                        } else if let errorMessage = importViewModel.errorMessage {
                            ValidationMessageView(message: errorMessage)
                        }
                    }
                    .padding(.horizontal, AppSpacing.pageHorizontal)
                    .padding(.vertical, AppSpacing.pageVertical)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: CreateFlowDestination.self) { destination in
                switch destination {
                case .manualCreate:
                    CreatePostView(viewModel: manualCreateViewModel)
                        .environmentObject(appState)
                        .environmentObject(services)
                case .importedCreate:
                    CreatePostView(viewModel: manualCreateViewModel)
                        .environmentObject(appState)
                        .environmentObject(services)
                case .voiceImport:
                    RecipeVoiceImportView(
                        viewModel: RecipeVoiceImportViewModel(
                            voiceTranscriptionService: activeVoiceTranscriptionService,
                            recipeImportService: activeRecipeImportService
                        ),
                        onUseRecipe: { draft in
                            handleImportedDraftSelection(draft)
                        }
                    )
                        .environmentObject(appState)
                }
            }
            .photosPicker(
                isPresented: $isShowingLibraryPicker,
                selection: $selectedLibraryItem,
                matching: .images,
                photoLibrary: .shared()
            )
            .confirmationDialog(
                strings.importSourceTitle,
                isPresented: $isShowingSourceDialog,
                titleVisibility: .visible
            ) {
                Button(strings.takePhoto) {
                    Task {
                        await openCameraIfPossible()
                    }
                }

                Button(strings.chooseFromLibrary) {
                    importViewModel.beginImageSelection()
                    isShowingLibraryPicker = true
                }

                Button(strings.genericCancel, role: .cancel) {
                    importViewModel.setSelectionCancelled()
                }
            }
            .sheet(isPresented: $isShowingCamera) {
                CameraPickerView(
                    onImagePicked: { image in
                        isShowingCamera = false
                        Task {
                            await importViewModel.processImage(image)
                            if importViewModel.state == .reviewReady {
                                isShowingImportedReview = true
                            }
                        }
                    },
                    onCancel: {
                        isShowingCamera = false
                        importViewModel.setSelectionCancelled()
                    }
                )
                .ignoresSafeArea()
            }
            .sheet(isPresented: $isShowingImportedReview) {
                ImportedRecipeReviewView(
                    viewModel: importViewModel,
                    onUseRecipe: { draft in
                        isShowingImportedReview = false
                        handleImportedDraftSelection(draft)
                    },
                    onCancel: {
                        importViewModel.cancelReview()
                    }
                )
                .environmentObject(appState)
            }
            .confirmationDialog(
                strings.importReplaceDraftTitle,
                isPresented: $isShowingDraftReplacementConfirmation,
                titleVisibility: .visible,
                presenting: pendingImportedDraft
            ) { draft in
                Button(strings.importReplaceDraftConfirm, role: .destructive) {
                    useImportedDraft(draft)
                }

                Button(strings.genericCancel, role: .cancel) {
                    pendingImportedDraft = nil
                }
            } message: { _ in
                Text(strings.importReplaceDraftMessage)
            }
            .task {
                importViewModel.updateLanguage(appState.selectedLanguage)
                manualCreateViewModel.updateLanguage(appState.selectedLanguage)
            }
            .onChange(of: selectedLibraryItem) { item in
                guard let item else { return }
                Task {
                    await processLibraryItem(item)
                }
            }
            .onReceive(appState.$selectedLanguage) { language in
                importViewModel.updateLanguage(language)
                manualCreateViewModel.updateLanguage(language)
            }
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()

            Text(strings.createStartNavTitle)
                .appText(AppTypography.sectionTitle, color: AppColors.primary)

            Spacer()
        }
        .frame(minHeight: 44)
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            (
                Text(strings.createStartQuestionLeading + " ")
                    .foregroundColor(AppColors.textPrimary)
                +
                Text(strings.createStartQuestionTrailing)
                    .foregroundColor(AppColors.primary)
            )
            .font(AppTypography.hero)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var scanRecipeCard: some View {
        Button {
            importViewModel.clearError()
            isShowingSourceDialog = true
        } label: {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: AppRadii.large, style: .continuous)
                    .fill(AppColors.primary)

                recipeIllustration
                    .padding(.top, AppSpacing.md)
                    .padding(.trailing, AppSpacing.md)

                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    MunchiiTag(
                        title: strings.createStartNewBadge,
                        foreground: AppColors.textPrimary,
                        background: AppColors.accentWarm
                    )
                    .fixedSize()

                    Spacer(minLength: 0)

                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        ZStack {
                            RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 56, height: 56)

                            Image(systemName: "camera")
                                .font(.system(size: 22, weight: .medium))
                                .foregroundStyle(Color.white)
                        }

                        Text(strings.createStartScanTitle)
                            .appText(AppTypography.bodyEmphasis, color: Color.white, lineSpacing: 2)

                        Text(strings.createStartScanBody)
                            .appText(AppTypography.body, color: Color.white.opacity(0.88), lineSpacing: 2)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: 240, alignment: .leading)
                    }

                    HStack {
                        Label(strings.createStartScanCTA, systemImage: "sparkles")
                            .appText(AppTypography.captionEmphasis, color: AppColors.primary, lineSpacing: 1)
                            .padding(.horizontal, AppSpacing.md)
                            .frame(minHeight: 42)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadii.pill, style: .continuous))

                        Spacer(minLength: 0)
                    }
                }
                .padding(AppSpacing.lg)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 312)
            .shadow(color: AppColors.primary.opacity(0.18), radius: 24, x: 0, y: 14)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(strings.createStartScanTitle)
        .accessibilityHint(strings.createStartScanBody)
    }

    private var writeManuallyCard: some View {
        NavigationLink(value: CreateFlowDestination.manualCreate) {
            AppCard(padding: AppSpacing.md) {
                HStack(spacing: AppSpacing.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                            .fill(AppColors.background)
                            .frame(width: 44, height: 44)

                        Image(systemName: "fork.knife")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppColors.textPrimary)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(strings.createStartManualTitle)
                            .appText(AppTypography.bodyEmphasis)

                        Text(strings.createStartManualBody)
                            .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(AppColors.textTertiary)
                        .frame(width: 44, height: 44)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(strings.createStartManualTitle)
        .accessibilityHint(strings.createStartManualBody)
    }

    private var recordWithVoiceCard: some View {
        NavigationLink(value: CreateFlowDestination.voiceImport) {
            AppCard(padding: AppSpacing.md) {
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack(spacing: AppSpacing.md) {
                        ZStack {
                            RoundedRectangle(cornerRadius: AppRadii.medium, style: .continuous)
                                .fill(AppColors.background)
                                .frame(width: 44, height: 44)

                            Image(systemName: "mic")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(AppColors.primary)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(strings.createStartVoiceTitle)
                                .appText(AppTypography.bodyEmphasis)

                            Text(strings.createStartVoiceBody)
                                .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)
                        }

                        Spacer(minLength: 0)

                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(AppColors.textTertiary)
                            .frame(width: 44, height: 44)
                    }

                    Text(strings.createStartVoiceHelper)
                        .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(strings.createStartVoiceTitle)
        .accessibilityHint(strings.createStartVoiceBody)
    }

    private var recognizingStateCard: some View {
        AppCard(padding: AppSpacing.md) {
            HStack(spacing: AppSpacing.sm) {
                ProgressView()
                    .tint(AppColors.primary)

                Text(importViewModel.statusMessage ?? strings.ocrReadingRecipe)
                    .appText(AppTypography.caption, color: AppColors.textSecondary, lineSpacing: 1)

                Spacer(minLength: 0)
            }
        }
    }

    private var recipeIllustration: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.9))
                .frame(width: 128, height: 164)
                .rotationEffect(.degrees(8))

            VStack(alignment: .leading, spacing: 10) {
                Text("Nonna's Ragu")
                    .font(.custom("InstrumentSerif-Italic", size: 18, relativeTo: .title3))
                    .foregroundStyle(AppColors.textPrimary.opacity(0.8))

                ForEach(0..<5, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(AppColors.divider.opacity(index == 0 ? 0.7 : 0.45))
                        .frame(width: CGFloat(78 - (index * 6)), height: 6)
                }

                Spacer()

                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppColors.accentWarm.opacity(0.75))
                    .frame(height: 42)
            }
            .padding(14)
            .frame(width: 128, height: 164, alignment: .topLeading)
            .rotationEffect(.degrees(8))
        }
    }

    private func openCameraIfPossible() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            importViewModel.setCameraUnavailable()
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            importViewModel.beginImageSelection()
            isShowingCamera = true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                importViewModel.beginImageSelection()
                isShowingCamera = true
            } else {
                importViewModel.setCameraPermissionDenied()
            }
        case .denied, .restricted:
            importViewModel.setCameraPermissionDenied()
        @unknown default:
            importViewModel.setCameraUnavailable()
        }
    }

    private func processLibraryItem(_ item: PhotosPickerItem) async {
        importViewModel.beginImageSelection()
        defer { selectedLibraryItem = nil }

        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            importViewModel.setSelectionCancelled()
            return
        }

        await importViewModel.processImage(image)
        if importViewModel.state == .reviewReady {
            isShowingImportedReview = true
        }
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var activeVoiceTranscriptionService: VoiceTranscriptionServiceProtocol {
        appState.isDemoSession ? MockVoiceTranscriptionService() : services.voiceTranscriptionService
    }

    private var activeRecipeImportService: RecipeImportServiceProtocol {
        appState.isDemoSession ? MockRecipeImportService() : services.recipeImportService
    }

    private func handleImportedDraftSelection(_ draft: ImportedRecipeDraft) {
        if manualCreateViewModel.hasUnsavedDraftContent {
            pendingImportedDraft = draft
            isShowingDraftReplacementConfirmation = true
            return
        }

        useImportedDraft(draft)
    }

    private func useImportedDraft(_ draft: ImportedRecipeDraft) {
        pendingImportedDraft = nil
        let didApplyDraft = manualCreateViewModel.applyImportedRecipeDraft(draft)
        guard didApplyDraft else { return }

        importViewModel.finishReview()
        createPath.append(.importedCreate)
    }
}

private enum CreateFlowDestination: Hashable {
    case manualCreate
    case importedCreate
    case voiceImport
}

struct CreateRecipeView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            CreateRecipeView(
                manualCreateViewModel: CreatePostViewModel(),
                importViewModel: RecipePhotoImportViewModel()
            )
                .previewDisplayName("Start")

            CreateRecipeView(
                manualCreateViewModel: CreatePostViewModel(),
                importViewModel: RecipePhotoImportViewModel(
                    previewState: .structuringRecipe,
                    language: .english
                )
            )
            .previewDisplayName("Loading")

            CreateRecipeView(
                manualCreateViewModel: CreatePostViewModel(),
                importViewModel: RecipePhotoImportViewModel(
                    previewState: .failed,
                    language: .english,
                    errorMessage: AppStrings(language: .english).ocrCameraUnavailable
                )
            )
            .previewDisplayName("Error")
        }
        .environmentObject(AppState.previewOnboarded)
        .environmentObject(AppServices.mock)
    }
}
