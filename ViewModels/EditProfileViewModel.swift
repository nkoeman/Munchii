import Combine
import Foundation

final class EditProfileViewModel: ObservableObject {
    @Published var displayName: String
    @Published var bio: String
    @Published var preferredLanguage: AppLanguage
    @Published private(set) var validationMessage: String?
    @Published private(set) var isSaving = false

    init(user: User) {
        displayName = user.displayName
        bio = user.bio
        preferredLanguage = user.preferredLanguage ?? AppLanguage.storedOrDeviceDefault()
    }

    var canSave: Bool {
        !trimmedDisplayName.isEmpty
    }

    @discardableResult
    @MainActor
    func save(into appState: AppState) async -> Bool {
        let strings = AppStrings(language: appState.selectedLanguage)
        guard canSave else {
            validationMessage = strings.editValidationDisplayName
            return false
        }

        guard !isSaving else { return false }
        isSaving = true
        validationMessage = nil

        do {
            try await appState.updateCurrentUser(
                displayName: trimmedDisplayName,
                bio: trimmedBio
            )
            isSaving = false
            return true
        } catch {
            validationMessage = strings.editSaveError
            isSaving = false
            return false
        }
    }

    @MainActor
    func updateLanguage(into appState: AppState) async {
        do {
            try await appState.updateLanguagePreference(preferredLanguage)
            validationMessage = nil
        } catch {
            validationMessage = AppStrings(language: appState.selectedLanguage).editLanguageSaveError
        }
    }

    var trimmedDisplayName: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedBio: String {
        bio.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
