import SwiftUI

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @StateObject private var viewModel: EditProfileViewModel

    init(user: User) {
        _viewModel = StateObject(wrappedValue: EditProfileViewModel(user: user))
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: AppSpacing.lg) {
                    FormSectionCard(
                        title: strings.editProfileSectionTitle,
                        caption: strings.editProfileSectionCaption
                    ) {
                        VStack(alignment: .leading, spacing: AppSpacing.md) {
                            AvatarView(initials: previewInitials, size: 88)
                                .frame(maxWidth: .infinity)
                                .padding(.bottom, AppSpacing.xs)

                            TextField(strings.editDisplayName, text: $viewModel.displayName)
                                .textFieldStyle(AppTextFieldStyle())
                                .accessibilityLabel(strings.editDisplayName)

                            TextEditorPlaceholder(
                                text: $viewModel.bio,
                                placeholder: strings.editBioPlaceholder,
                                minHeight: 132
                            )
                            .accessibilityLabel(strings.editBioPlaceholder)

                            if let message = viewModel.validationMessage {
                                ValidationMessageView(message: message)
                            }
                        }
                    }

                    FormSectionCard(
                        title: strings.editLanguageTitle,
                        caption: strings.editLanguageCaption
                    ) {
                        Picker(strings.editLanguageTitle, selection: $viewModel.preferredLanguage) {
                            ForEach(AppLanguage.allCases) { language in
                                Text(language.displayName).tag(language)
                            }
                        }
                        .pickerStyle(.menu)
                        .onChange(of: viewModel.preferredLanguage) { _ in
                            Task {
                                await viewModel.updateLanguage(into: appState)
                            }
                        }
                    }

                    VStack(spacing: AppSpacing.sm) {
                        Button {
                            Task {
                                if await viewModel.save(into: appState) {
                                    dismiss()
                                }
                            }
                        } label: {
                            if viewModel.isSaving {
                                ProgressView()
                                    .tint(AppColors.background)
                            } else {
                                Text(strings.editSaveProfile)
                            }
                        }
                        .buttonStyle(AppPrimaryButtonStyle(isDisabled: !viewModel.canSave || viewModel.isSaving))
                        .disabled(!viewModel.canSave || viewModel.isSaving)

                        Button {
                            dismiss()
                        } label: {
                            Text(strings.genericCancel)
                        }
                        .buttonStyle(AppSecondaryButtonStyle())
                    }
                }
                .padding(.horizontal, AppSpacing.md)
                .padding(.vertical, AppSpacing.lg)
            }
        }
        .navigationTitle(strings.editProfileTitle)
    }

    private var strings: AppStrings {
        AppStrings(language: appState.selectedLanguage)
    }

    private var previewInitials: String {
        let parts = viewModel.trimmedDisplayName
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }

        let initials = parts.map(String.init).joined().uppercased()
        return initials.isEmpty ? "P" : initials
    }
}

struct EditProfileView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            EditProfileView(user: MockDataService.shared.currentUser())
                .environmentObject(AppState.previewOnboarded)
        }
    }
}
