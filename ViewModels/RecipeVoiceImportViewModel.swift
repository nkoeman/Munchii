import Foundation

enum VoiceRecordingState: Equatable {
    case idle
    case requestingPermission
    case recording
    case recorded
    case transcribing
    case transcriptReady
    case structuringRecipe
    case reviewReady
    case failed
}

@MainActor
final class RecipeVoiceImportViewModel: ObservableObject, ImportedRecipeDraftReviewing {
    @Published private(set) var recordingState: VoiceRecordingState = .idle
    @Published private(set) var elapsedSeconds = 0
    @Published private(set) var audioFileURL: URL?
    @Published private(set) var errorMessage: String?
    @Published var transcript: String = ""
    @Published var importedDraft: ImportedRecipeDraft?

    let maxRecordingDurationSeconds: Int

    private let audioRecorderService: AudioRecorderServiceProtocol
    private let voiceTranscriptionService: VoiceTranscriptionServiceProtocol
    private let recipeImportService: RecipeImportServiceProtocol
    private var timer: Timer?
    private var language: AppLanguage = .english

    init(
        audioRecorderService: AudioRecorderServiceProtocol = AVAudioRecorderService(),
        voiceTranscriptionService: VoiceTranscriptionServiceProtocol = MockVoiceTranscriptionService(),
        recipeImportService: RecipeImportServiceProtocol = MockRecipeImportService(),
        maxRecordingDurationSeconds: Int = 300
    ) {
        self.audioRecorderService = audioRecorderService
        self.voiceTranscriptionService = voiceTranscriptionService
        self.recipeImportService = recipeImportService
        self.maxRecordingDurationSeconds = maxRecordingDurationSeconds
    }

    convenience init(
        previewState: VoiceRecordingState,
        language: AppLanguage = .english,
        elapsedSeconds: Int = 0,
        errorMessage: String? = nil,
        audioFileURL: URL? = nil,
        transcript: String = "",
        importedDraft: ImportedRecipeDraft? = nil
    ) {
        self.init(
            audioRecorderService: PreviewAudioRecorderService(),
            voiceTranscriptionService: MockVoiceTranscriptionService(),
            recipeImportService: MockRecipeImportService()
        )
        self.language = language
        self.recordingState = previewState
        self.elapsedSeconds = elapsedSeconds
        self.errorMessage = errorMessage
        self.audioFileURL = audioFileURL
        self.transcript = transcript
        self.importedDraft = importedDraft
    }

    var isRecording: Bool {
        recordingState == .recording
    }

    var canTranscribe: Bool {
        recordingState == .recorded && audioFileURL != nil
    }

    var isProcessing: Bool {
        recordingState == .transcribing || recordingState == .structuringRecipe
    }

    var formattedDuration: String {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var statusMessage: String? {
        let strings = AppStrings(language: language)

        switch recordingState {
        case .transcribing:
            return strings.voiceTranscribing
        case .structuringRecipe:
            return strings.voiceCreatingRecipeDraft
        default:
            return nil
        }
    }

    var canCreateDraftFromTranscript: Bool {
        transcript.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20
    }

    func updateLanguage(_ language: AppLanguage) {
        self.language = language
    }

    func start() async {
        guard !isProcessing else { return }

        resetImportedState()
        recordingState = .requestingPermission

        let hasPermission = await audioRecorderService.requestPermission()
        guard hasPermission else {
            recordingState = .failed
            errorMessage = AppStrings(language: language).voicePermissionDenied
            return
        }

        do {
            audioRecorderService.deleteTemporaryRecording()
            audioFileURL = nil
            elapsedSeconds = 0
            try await audioRecorderService.startRecording()
            recordingState = .recording
            startTimer()
        } catch {
            recordingState = .failed
            errorMessage = AppStrings(language: language).voiceStartError
        }
    }

    func stop() async {
        guard recordingState == .recording else { return }
        stopTimer()

        do {
            audioFileURL = try await audioRecorderService.stopRecording()
            recordingState = .recorded
        } catch {
            recordingState = .failed
            errorMessage = AppStrings(language: language).voiceSaveError
        }
    }

    func transcribeRecording() async {
        guard canTranscribe, let audioFileURL else { return }

        let strings = AppStrings(language: language)
        resetImportedState()

        guard elapsedSeconds >= 5 else {
            recordingState = .failed
            errorMessage = strings.voiceRecordingTooShort
            return
        }

        do {
            recordingState = .transcribing
            let transcript = try await voiceTranscriptionService.transcribeAudio(
                fileURL: audioFileURL,
                language: language
            )
            let trimmedTranscript = transcript.trimmingCharacters(in: .whitespacesAndNewlines)

            guard trimmedTranscript.count >= 20 else {
                recordingState = .failed
                errorMessage = strings.voiceCreateDraftError
                return
            }

            self.transcript = trimmedTranscript
            await createRecipeDraftFromTranscript()
        } catch let error as VoiceTranscriptionServiceError {
            switch error {
            case .fileTooLarge:
                errorMessage = strings.voiceRecordingTooLarge
            case .authenticationRequired:
                errorMessage = strings.importRecipeAuthenticationRequired
            case .fileMissing, .invalidResponse, .emptyTranscript:
                errorMessage = strings.voiceCreateDraftError
            }
            recordingState = .failed
        } catch {
            errorMessage = strings.voiceCreateDraftError
            recordingState = .failed
        }
    }

    func createRecipeDraftFromTranscript() async {
        let strings = AppStrings(language: language)
        let trimmedTranscript = transcript.trimmingCharacters(in: .whitespacesAndNewlines)

        guard trimmedTranscript.count >= 20 else {
            errorMessage = strings.voiceTranscriptTooShort
            return
        }

        errorMessage = nil

        do {
            recordingState = .structuringRecipe
            let importedRecipe = try await recipeImportService.parseRecipeText(
                rawText: trimmedTranscript,
                language: language
            )

            importedDraft = importedRecipe.normalizedForReview
            recordingState = .reviewReady
        } catch let error as RecipeImportServiceError {
            switch error {
            case .authenticationRequired:
                errorMessage = strings.importRecipeAuthenticationRequired
            case .invalidResponse:
                errorMessage = strings.voiceCreateDraftError
            }
            recordingState = .failed
        } catch {
            errorMessage = strings.voiceCreateDraftError
            recordingState = .failed
        }
    }

    func updateTranscript(_ value: String) {
        transcript = value
        if recordingState == .failed, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = nil
            recordingState = .transcriptReady
        }
    }

    func finishReview() {
        cleanup()
        resetImportedState()
        recordingState = .idle
        elapsedSeconds = 0
    }

    func cancelReview() {
        importedDraft = nil
        errorMessage = nil
        recordingState = audioFileURL == nil ? .idle : .recorded
    }

    func cancelTranscriptReview() {
        importedDraft = nil
        errorMessage = nil
        recordingState = audioFileURL == nil ? .idle : .recorded
    }

    func cancel() {
        cleanup()
        resetImportedState()
        elapsedSeconds = 0
        recordingState = .idle
    }

    func recordAgain() {
        cleanup()
        resetImportedState()
        elapsedSeconds = 0
        recordingState = .idle
    }

    func cleanup() {
        stopTimer()
        audioRecorderService.cancelRecording()
        audioRecorderService.deleteTemporaryRecording()
        audioFileURL = nil
    }

    func updateTitle(_ value: String) {
        guard importedDraft != nil else { return }
        importedDraft?.title = value
    }

    func updateServings(_ value: String) {
        guard importedDraft != nil else { return }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        importedDraft?.servings = Int(trimmed)
    }

    func addIngredient() {
        guard importedDraft != nil else { return }
        importedDraft?.ingredients.append(ImportedIngredientDraft())
    }

    func removeIngredient(_ ingredientID: UUID) {
        guard importedDraft != nil else { return }
        importedDraft?.ingredients.removeAll { $0.id == ingredientID }
        if importedDraft?.ingredients.isEmpty == true {
            importedDraft?.ingredients = [ImportedIngredientDraft()]
        }
    }

    func updateIngredientName(_ value: String, ingredientID: UUID) {
        mutateIngredient(ingredientID) { $0.name = value }
    }

    func updateIngredientQuantity(_ value: String, ingredientID: UUID) {
        mutateIngredient(ingredientID) { $0.quantity = value.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty }
    }

    func updateIngredientUnit(_ value: String, ingredientID: UUID) {
        mutateIngredient(ingredientID) { $0.unit = value.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty }
    }

    func addStep() {
        guard importedDraft != nil else { return }
        let nextOrder = (importedDraft?.steps.count ?? 0) + 1
        importedDraft?.steps.append(ImportedStepDraft(order: nextOrder))
    }

    func removeStep(_ stepID: UUID) {
        guard importedDraft != nil else { return }
        importedDraft?.steps.removeAll { $0.id == stepID }
        if importedDraft?.steps.isEmpty == true {
            importedDraft?.steps = [ImportedStepDraft(order: 1)]
        }
        normalizeStepOrder()
    }

    func updateStepInstruction(_ value: String, stepID: UUID) {
        mutateStep(stepID) { $0.instruction = value }
    }

    func updateStepDuration(_ value: String, stepID: UUID) {
        mutateStep(stepID) { step in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            step.durationMinutes = Int(trimmed)
        }
    }

    private func resetImportedState() {
        errorMessage = nil
        transcript = ""
        importedDraft = nil
    }

    private func mutateIngredient(_ ingredientID: UUID, mutation: (inout ImportedIngredientDraft) -> Void) {
        guard let index = importedDraft?.ingredients.firstIndex(where: { $0.id == ingredientID }) else { return }
        mutation(&importedDraft!.ingredients[index])
    }

    private func mutateStep(_ stepID: UUID, mutation: (inout ImportedStepDraft) -> Void) {
        guard let index = importedDraft?.steps.firstIndex(where: { $0.id == stepID }) else { return }
        mutation(&importedDraft!.steps[index])
    }

    private func normalizeStepOrder() {
        guard var steps = importedDraft?.steps else { return }
        steps = steps.enumerated().map { index, step in
            ImportedStepDraft(
                id: step.id,
                order: index + 1,
                instruction: step.instruction,
                durationMinutes: step.durationMinutes,
                originalText: step.originalText
            )
        }
        importedDraft?.steps = steps
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.elapsedSeconds += 1
                if self.elapsedSeconds >= self.maxRecordingDurationSeconds {
                    await self.stop()
                }
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

private final class PreviewAudioRecorderService: AudioRecorderServiceProtocol {
    func requestPermission() async -> Bool { true }
    func startRecording() async throws {}
    func stopRecording() async throws -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("preview.m4a")
    }
    func cancelRecording() {}
    func deleteTemporaryRecording() {}
}

private extension ImportedRecipeDraft {
    var normalizedForReview: ImportedRecipeDraft {
        ImportedRecipeDraft(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            servings: servings,
            ingredients: ingredients.isEmpty ? [ImportedIngredientDraft()] : ingredients,
            steps: steps.isEmpty ? [ImportedStepDraft(order: 1)] : steps.sorted { $0.order < $1.order },
            warnings: warnings.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        )
    }
}

private extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
