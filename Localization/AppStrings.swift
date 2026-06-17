import Foundation

struct AppStrings {
    let language: AppLanguage

    var appName: String { "Munchii" }
    var appTagline: String { localized(en: "Inspired cooking", nl: "Kook geïnspireerd") }

    var genericSave: String { localized(en: "Save", nl: "Bewaar") }
    var genericCancel: String { localized(en: "Cancel", nl: "Annuleren") }
    var genericDelete: String { localized(en: "Delete", nl: "Verwijderen") }
    var genericCreate: String { localized(en: "Create", nl: "Maken") }
    var genericDone: String { localized(en: "Done", nl: "Klaar") }
    var genericRetry: String { localized(en: "Retry", nl: "Opnieuw") }
    var genericSearch: String { localized(en: "Search", nl: "Zoeken") }
    var genericLoading: String { localized(en: "Loading", nl: "Laden") }
    var genericProfile: String { localized(en: "Profile", nl: "Profiel") }
    var cookbookTitle: String { localized(en: "Your cookbook", nl: "Jouw kookboek") }
    var cookbookSubtitle: String { localized(en: "Recipes you create and save will live here.", nl: "Recepten die je maakt en bewaart komen hier te staan.") }
    var cookbookMenusTitle: String { localized(en: "Menus", nl: "Menu's") }
    var cookbookMenusSubtitle: String { localized(en: "Curated groupings for the recipes you want to return to together.", nl: "Samengestelde verzamelingen voor recepten waar je samen naar terug wilt keren.") }
    var cookbookMyRecipesTitle: String { localized(en: "My Recipes", nl: "Mijn recepten") }
    var cookbookMyRecipesSubtitle: String { localized(en: "A personal shelf of the dishes you've published.", nl: "Een persoonlijke plank met gerechten die je hebt gepubliceerd.") }
    var cookbookSavedRecipesTitle: String { localized(en: "Saved Recipes", nl: "Bewaarde recepten") }
    var cookbookSavedRecipesSubtitle: String { localized(en: "Recipes from other cooks you'll want to return to.", nl: "Recepten van andere koks waar je naar terug wilt keren.") }
    var cookbookLoadError: String { localized(en: "Couldn't load your cookbook right now.", nl: "We konden je kookboek nu niet laden.") }
    var cookbookMenusEmptyTitle: String { localized(en: "No menus yet", nl: "Nog geen menu's") }
    var cookbookMenusEmptyMessage: String { localized(en: "Create a menu to gather recipes for the table you have in mind.", nl: "Maak een menu om recepten te verzamelen voor de tafel die je voor ogen hebt.") }
    var cookbookMyRecipesEmptyTitle: String { localized(en: "No recipes yet", nl: "Nog geen recepten") }
    var cookbookMyRecipesEmptyMessage: String { localized(en: "The recipes you create will appear here.", nl: "De recepten die je maakt verschijnen hier.") }
    var cookbookSavedRecipesEmptyTitle: String { localized(en: "No saved recipes", nl: "Geen bewaarde recepten") }
    var cookbookSavedRecipesEmptyMessage: String { localized(en: "Recipes you save from Explore will appear here.", nl: "Recepten die je uit Explore bewaart verschijnen hier.") }
    var saveRecipe: String { localized(en: "Save recipe", nl: "Recept bewaren") }
    var removeSavedRecipe: String { localized(en: "Remove saved recipe", nl: "Bewaard recept verwijderen") }
    var savedToCookbook: String { localized(en: "Saved to Cookbook", nl: "Bewaard in Kookboek") }
    var removedFromCookbook: String { localized(en: "Removed from Cookbook", nl: "Verwijderd uit Kookboek") }
    var saveRecipeError: String { localized(en: "Couldn't update cookbook", nl: "We konden je kookboek niet bijwerken.") }
    var saveRequiresSignIn: String { localized(en: "Sign in to save recipes", nl: "Log in om recepten te bewaren") }
    var newMenu: String { localized(en: "New menu", nl: "Nieuw menu") }
    var menuName: String { localized(en: "Menu name", nl: "Menunaam") }
    var menuNamePlaceholder: String { localized(en: "Weekend dinner", nl: "Weekenddiner") }
    var createMenu: String { localized(en: "Create menu", nl: "Menu maken") }
    var addToMenu: String { localized(en: "Add to menu", nl: "Aan menu toevoegen") }
    var removeFromMenu: String { localized(en: "Remove from menu", nl: "Uit menu verwijderen") }
    var renameMenu: String { localized(en: "Rename menu", nl: "Menu hernoemen") }
    var deleteMenu: String { localized(en: "Delete menu", nl: "Menu verwijderen") }
    var menuDeleteTitle: String { localized(en: "Delete menu?", nl: "Menu verwijderen?") }
    var menuDeleteMessage: String { localized(en: "Recipes will stay in your cookbook.", nl: "Recepten blijven in je kookboek.") }
    var menuNameRequired: String { localized(en: "Enter a menu name", nl: "Vul een menunaam in") }
    func menuNameTooLong(_ limit: Int) -> String { localized(en: "Use \(limit) characters or fewer", nl: "Gebruik \(limit) tekens of minder") }
    var menuNameDuplicate: String { localized(en: "You already have a menu with that name", nl: "Je hebt al een menu met die naam") }
    var menuUpdateError: String { localized(en: "Couldn't update your menu. Please try again.", nl: "We konden je menu niet bijwerken. Probeer het opnieuw.") }
    var menuCreated: String { localized(en: "Menu created", nl: "Menu gemaakt") }
    var menuUpdated: String { localized(en: "Menu updated", nl: "Menu bijgewerkt") }
    var alreadyInMenu: String { localized(en: "Already in this menu", nl: "Staat al in dit menu") }
    func addedToMenu(_ name: String) -> String { localized(en: "Added to \(name)", nl: "Toegevoegd aan \(name)") }
    var removedFromMenu: String { localized(en: "Removed from menu", nl: "Uit menu verwijderd") }
    func menuRecipeCount(_ count: Int) -> String {
        let englishUnit = count == 1 ? "recipe" : "recipes"
        let dutchUnit = count == 1 ? "recept" : "recepten"
        return localized(en: "\(count) \(englishUnit)", nl: "\(count) \(dutchUnit)")
    }
    var menuNoRecipesTitle: String { localized(en: "No recipes yet", nl: "Nog geen recepten") }
    var menuNoRecipesMessage: String { localized(en: "Add recipes from your cookbook to this menu.", nl: "Voeg recepten uit je kookboek toe aan dit menu.") }

    var tabExplore: String { localized(en: "Explore", nl: "Explore") }
    var tabCreate: String { localized(en: "Create", nl: "Maken") }
    var tabProfile: String { localized(en: "You", nl: "Jij") }
    var tabCookbook: String { localized(en: "Cookbook", nl: "Kookboek") }

    var loginSubtitle: String {
        localized(
            en: "Cook inspired. Save what worked, share what felt good, and keep your kitchen close.",
            nl: "Kook geïnspireerd. Bewaar wat werkte, deel wat goed voelde en houd je keuken dichtbij."
        )
    }
    var continueWithApple: String { localized(en: "Continue with Apple", nl: "Ga verder met Apple") }
    var continueWithGoogle: String { localized(en: "Continue with Google", nl: "Ga verder met Google") }
    var continueWithEmail: String { localized(en: "Continue with Email", nl: "Ga verder met e-mail") }
    var continueAsDemo: String { localized(en: "Try demo mode", nl: "Probeer demo-modus") }
    var loginDisclaimer: String {
        localized(
            en: "Demo mode stays local. Apple and Google use Firebase Authentication.",
            nl: "Demomodus blijft lokaal. Apple en Google gebruiken Firebase-authenticatie."
        )
    }
    var authFallbackError: String { localized(en: "Could not sign in right now. Please try again.", nl: "Inloggen lukt nu niet. Probeer het opnieuw.") }
    var emailAuthSignInTitle: String { localized(en: "Sign in with email", nl: "Inloggen met e-mail") }
    var emailAuthCreateTitle: String { localized(en: "Create account", nl: "Account aanmaken") }
    var emailFieldTitle: String { localized(en: "Email", nl: "E-mail") }
    var passwordFieldTitle: String { localized(en: "Password", nl: "Wachtwoord") }
    var confirmPasswordFieldTitle: String { localized(en: "Confirm password", nl: "Bevestig wachtwoord") }
    var displayNameFieldTitle: String { localized(en: "Display name", nl: "Weergavenaam") }
    var emailAuthSignInButton: String { localized(en: "Sign in", nl: "Inloggen") }
    var emailAuthCreateButton: String { localized(en: "Create account", nl: "Account aanmaken") }
    var emailAuthModeLabel: String { localized(en: "Authentication mode", nl: "Authenticatiemodus") }
    var alreadyHaveAccount: String { localized(en: "Already have an account?", nl: "Heb je al een account?") }
    var newToPlated: String { localized(en: "New to Munchii?", nl: "Nieuw bij Munchii?") }
    var switchToSignIn: String { localized(en: "Sign in", nl: "Inloggen") }
    var switchToCreate: String { localized(en: "Create account", nl: "Account aanmaken") }
    var forgotPassword: String { localized(en: "Forgot password?", nl: "Wachtwoord vergeten?") }
    var forgotPasswordSuccess: String {
        localized(
            en: "We sent a password reset link if this email exists.",
            nl: "We hebben een resetlink gestuurd als dit e-mailadres bestaat."
        )
    }
    var emailValidationEmpty: String { localized(en: "Enter your email", nl: "Vul je e-mailadres in") }
    var emailValidationInvalid: String { localized(en: "Enter a valid email address", nl: "Vul een geldig e-mailadres in") }
    var passwordValidationEmpty: String { localized(en: "Enter your password", nl: "Vul je wachtwoord in") }
    var passwordValidationShort: String { localized(en: "Use at least 6 characters", nl: "Gebruik minimaal 6 tekens") }
    var confirmPasswordValidationEmpty: String { localized(en: "Confirm your password", nl: "Bevestig je wachtwoord") }
    var confirmPasswordValidationMismatch: String { localized(en: "Passwords do not match", nl: "Wachtwoorden komen niet overeen") }
    var emailAuthDisplayNameHint: String {
        localized(
            en: "This can stay simple. You can refine it later.",
            nl: "Dit mag eenvoudig blijven. Je kunt het later verfijnen."
        )
    }
    var emailAuthLoadingSignIn: String { localized(en: "Signing you in...", nl: "Je wordt ingelogd...") }
    var emailAuthLoadingCreate: String { localized(en: "Creating your account...", nl: "Je account wordt aangemaakt...") }

    func authMessage(for error: AuthServiceError) -> String {
        switch error {
        case .cancelled:
            return localized(en: "Sign-in was cancelled.", nl: "Inloggen is geannuleerd.")
        case .unavailable:
            return localized(en: "This sign-in option is not available yet.", nl: "Deze inlogoptie is nog niet beschikbaar.")
        case .missingConfiguration:
            return localized(en: "Sign-in is not fully configured.", nl: "Inloggen is nog niet volledig ingesteld.")
        case .missingPresentationContext:
            return localized(en: "Could not open the sign-in screen.", nl: "Het inlogscherm kon niet worden geopend.")
        case .invalidCredential:
            return localized(en: "Could not verify your sign-in.", nl: "We konden je inloggegevens niet verifiëren.")
        case .invalidEmail:
            return emailValidationInvalid
        case .userNotFound, .wrongPassword:
            return localized(en: "We couldn't match that email and password.", nl: "We konden dat e-mailadres en wachtwoord niet koppelen.")
        case .emailAlreadyInUse:
            return localized(en: "That email address is already in use.", nl: "Dat e-mailadres is al in gebruik.")
        case .weakPassword:
            return passwordValidationShort
        case .networkError:
            return localized(en: "Please check your connection and try again.", nl: "Controleer je verbinding en probeer het opnieuw.")
        case .underlying:
            return authFallbackError
        }
    }

    func onboardingStep(current: Int, total: Int) -> String {
        localized(en: "Step \(current) of \(total)", nl: "Stap \(current) van \(total)")
    }
    var onboardingBack: String { localized(en: "Back", nl: "Terug") }
    var onboardingNext: String { localized(en: "Next", nl: "Volgende") }
    var onboardingEnter: String { localized(en: "Enter Munchii", nl: "Open Munchii") }
    var onboardingSaveError: String {
        localized(
            en: "We couldn't save your preferences. Please try again.",
            nl: "We konden je voorkeuren niet bewaren. Probeer het opnieuw."
        )
    }

    var chooseLanguageTitle: String { localized(en: "Choose your language", nl: "Kies je taal") }
    var chooseLanguageSubtitle: String { localized(en: "You can change this later in your profile.", nl: "Je kunt dit later wijzigen in je profiel.") }
    var chooseUsernameTitle: String { localized(en: "Choose your username", nl: "Kies je gebruikersnaam") }
    var chooseUsernameSubtitle: String { localized(en: "This is how others will find you on Munchii.", nl: "Zo kunnen anderen je vinden op Munchii.") }
    var usernamePlaceholder: String { localized(en: "yourname", nl: "jouwnaam") }
    var usernameHint: String { localized(en: "Use letters, numbers, or underscores.", nl: "Gebruik letters, cijfers of underscores.") }
    var usernameChecking: String { localized(en: "Checking...", nl: "Controleren...") }
    var usernameAvailable: String { localized(en: "Username available", nl: "Gebruikersnaam beschikbaar") }
    var usernameTaken: String { localized(en: "That username is already taken", nl: "Die gebruikersnaam is al in gebruik") }
    var usernameCheckFailed: String { localized(en: "We couldn't check that just now", nl: "We konden dat nu niet controleren") }
    var usernameEmpty: String { localized(en: "Choose a username to continue", nl: "Kies een gebruikersnaam om verder te gaan") }
    var usernameTooShort: String { localized(en: "Use at least 3 characters", nl: "Gebruik minimaal 3 tekens") }
    var usernameTooLong: String { localized(en: "Use 20 characters or fewer", nl: "Gebruik maximaal 20 tekens") }
    var usernameInvalidCharacters: String { localized(en: "Use letters, numbers, or underscores only", nl: "Gebruik alleen letters, cijfers of underscores") }

    var onboardingCuisineTitle: String { localized(en: "What do you love to cook?", nl: "Wat kook je het liefst?") }
    var onboardingCuisineSubtitle: String { localized(en: "Choose the flavor world you return to most often.", nl: "Kies de smaakwereld waar je het vaakst naar terugkeert.") }
    var onboardingCookingLevelTitle: String { localized(en: "How confident do you feel in the kitchen?", nl: "Hoe zeker voel je je in de keuken?") }
    var onboardingCookingLevelSubtitle: String { localized(en: "This helps shape the tone of the experience later.", nl: "Dit helpt later de toon van de ervaring te bepalen.") }
    var onboardingKitchenStyleTitle: String { localized(en: "What kind of cooking suits your week?", nl: "Wat voor koken past bij jouw week?") }
    var onboardingKitchenStyleSubtitle: String { localized(en: "Pick the style that feels most natural right now.", nl: "Kies de stijl die nu het meest natuurlijk voelt.") }

    func onboardingOption(_ option: String) -> String {
        switch option {
        case "Italian": return localized(en: "Italian", nl: "Italiaans")
        case "Mediterranean": return localized(en: "Mediterranean", nl: "Mediterraan")
        case "Asian": return localized(en: "Asian", nl: "Aziatisch")
        case "French": return localized(en: "French", nl: "Frans")
        case "Vegetarian": return localized(en: "Vegetarian", nl: "Vegetarisch")
        case "Beginner": return localized(en: "Beginner", nl: "Beginner")
        case "Home Cook": return localized(en: "Home Cook", nl: "Thuiskok")
        case "Advanced": return localized(en: "Advanced", nl: "Gevorderd")
        case "Quick & Simple": return localized(en: "Quick & Simple", nl: "Snel & eenvoudig")
        case "Elegant & Refined": return localized(en: "Elegant & Refined", nl: "Elegant & verfijnd")
        case "Rustic & Comforting": return localized(en: "Rustic & Comforting", nl: "Rustiek & vertrouwd")
        case "Healthy & Fresh": return localized(en: "Healthy & Fresh", nl: "Gezond & fris")
        default: return option
        }
    }

    var exploreSearchLabel: String { localized(en: "Search", nl: "Zoeken") }
    var exploreNotificationsLabel: String { localized(en: "Notifications", nl: "Meldingen") }
    func unreadNotifications(_ count: Int) -> String {
        localized(en: "\(count) unread", nl: "\(count) ongelezen")
    }
    var noUnreadNotifications: String { localized(en: "No unread notifications", nl: "Geen ongelezen meldingen") }
    var findCooks: String { localized(en: "Find cooks", nl: "Vind koks") }
    var discoverQuietKitchens: String { localized(en: "Discover quiet kitchens", nl: "Ontdek rustige keukens") }
    var exploreEmptyTitle: String { localized(en: "No recipes yet", nl: "Nog geen recepten") }
    var exploreEmptyMessage: String { localized(en: "Follow cooks to see their dishes.", nl: "Volg koks om hun gerechten te zien.") }
    var loadRecipesError: String { localized(en: "Couldn't load recipes right now.", nl: "We konden recepten nu niet laden.") }
    var likeUpdateError: String { localized(en: "Couldn't update that like right now.", nl: "We konden die like nu niet bijwerken.") }

    var searchTitle: String { localized(en: "Search", nl: "Zoeken") }
    var searchHeaderTitle: String { localized(en: "Find a dish, find a cook", nl: "Vind een gerecht, vind een kok") }
    var searchHeaderSubtitle: String { localized(en: "Search across recipes and cooks on Munchii.", nl: "Zoek door recepten en koks op Munchii.") }
    var searchPlaceholder: String { localized(en: "Search recipes or people", nl: "Zoek recepten of mensen") }
    var searchScopeRecipes: String { localized(en: "Recipes", nl: "Recepten") }
    var searchScopePeople: String { localized(en: "People", nl: "Mensen") }
    var searchRecipesEmptyTitle: String { localized(en: "No recipes found", nl: "Geen recepten gevonden") }
    var searchRecipesPromptTitle: String { localized(en: "Search recipes", nl: "Zoek recepten") }
    var searchRecipesEmptyMessage: String { localized(en: "Try a title or ingredient with a little more room to breathe.", nl: "Probeer een titel of ingrediënt met iets meer ruimte.") }
    var searchRecipesPromptMessage: String { localized(en: "Look for dishes by title or ingredient.", nl: "Zoek naar gerechten op titel of ingrediënt.") }
    var searchPeopleEmptyTitle: String { localized(en: "No cooks found", nl: "Geen koks gevonden") }
    var searchPeoplePromptTitle: String { localized(en: "Search people", nl: "Zoek mensen") }
    var searchPeopleEmptyMessage: String { localized(en: "Try a display name or username.", nl: "Probeer een weergavenaam of gebruikersnaam.") }
    var searchPeoplePromptMessage: String { localized(en: "Find cooks whose recipes you want in your circle.", nl: "Vind koks van wie je recepten in je kring wilt.") }
    var searchError: String { localized(en: "Couldn't search right now.", nl: "Zoeken lukt nu niet.") }
    var searchUsersError: String { localized(en: "Couldn't load cooks right now.", nl: "We konden koks nu niet laden.") }

    var createTitle: String { localized(en: "Recipe Title", nl: "Recepttitel") }
    var createStartNavTitle: String { localized(en: "New recipe", nl: "Nieuw recept") }
    var createStartQuestionLeading: String { localized(en: "How do you want to", nl: "Hoe wil je") }
    var createStartQuestionTrailing: String { localized(en: "start?", nl: "beginnen?") }
    var createStartNewBadge: String { localized(en: "NEW", nl: "NIEUW") }
    var createStartScanTitle: String { localized(en: "Scan a recipe", nl: "Scan een recept") }
    var createStartScanCTA: String { localized(en: "Scan with AI", nl: "Scan met AI") }
    var createStartScanBody: String {
        localized(
            en: "Snap a photo of a recipe card, cookbook page, or screenshot — we'll turn it into a Munchii recipe.",
            nl: "Maak een foto van een receptkaart, kookboekpagina of screenshot — dan maken we er een Munchii-recept van."
        )
    }
    var createStartVoiceTitle: String { localized(en: "Record with voice", nl: "Neem op met je stem") }
    var createStartVoiceBody: String {
        localized(
            en: "Talk through your dish and Munchii will turn it into a recipe draft.",
            nl: "Vertel hoe je het gerecht maakt en Munchii zet het om in een receptconcept."
        )
    }
    var createStartVoiceHelper: String {
        localized(
            en: "Mention the recipe name, servings, ingredients, amounts, and steps.",
            nl: "Noem de receptnaam, porties, ingrediënten, hoeveelheden en stappen."
        )
    }
    var createStartManualTitle: String { localized(en: "Write it yourself", nl: "Schrijf zelf") }
    var createStartManualBody: String { localized(en: "Build a recipe step by step.", nl: "Bouw je recept stap voor stap op.") }
    var voiceImportTitle: String { localized(en: "Record your recipe", nl: "Neem je recept op") }
    var voiceImportGuidance: String {
        localized(
            en: "Say the recipe name, servings, ingredients, amounts, and each step.",
            nl: "Noem de receptnaam, porties, ingrediënten, hoeveelheden en elke stap."
        )
    }
    var voiceImportHelperTitle: String { localized(en: "A calm first recording", nl: "Een rustige eerste opname") }
    var voiceImportHelperBody: String {
        localized(
            en: "Speak naturally. A single take is enough for now, and you can always record again.",
            nl: "Spreek op een natuurlijke manier. Eén opname is nu genoeg en je kunt altijd opnieuw opnemen."
        )
    }
    var voiceImportExample: String {
        localized(
            en: "Example: This is pasta for four people. Use 400 grams spaghetti, two cloves garlic...",
            nl: "Voorbeeld: Dit is pasta voor vier personen. Gebruik 400 gram spaghetti, twee tenen knoflook..."
        )
    }
    var voiceImportPrivacy: String {
        localized(
            en: "Your recording stays temporary and is only used to turn this into a recipe draft.",
            nl: "Je opname blijft tijdelijk en wordt alleen gebruikt om hier een receptconcept van te maken."
        )
    }
    var voiceStartRecording: String { localized(en: "Start recording", nl: "Start opname") }
    var voiceStopRecording: String { localized(en: "Stop recording", nl: "Stop opname") }
    var voiceRecording: String { localized(en: "Recording…", nl: "Aan het opnemen…") }
    var voiceRecorded: String { localized(en: "Recorded", nl: "Opgenomen") }
    var voiceRecordAgain: String { localized(en: "Record again", nl: "Opnieuw opnemen") }
    var voiceTranscribe: String { localized(en: "Transcribe", nl: "Transcript maken") }
    var voiceCreateRecipeDraft: String { localized(en: "Create recipe draft", nl: "Maak receptconcept") }
    var voiceTranscribing: String { localized(en: "Transcribing…", nl: "Transcript maken…") }
    var voiceStructuringRecipe: String { localized(en: "Creating recipe draft…", nl: "Receptconcept maken…") }
    var voiceCreatingRecipeDraft: String { localized(en: "Creating recipe draft…", nl: "Receptconcept maken…") }
    var voiceTranscriptReviewTitle: String { localized(en: "Review transcript", nl: "Transcript controleren") }
    var voiceTranscriptReviewCaption: String {
        localized(
            en: "Make quick edits before Munchii turns this into a recipe draft.",
            nl: "Pas de tekst aan voordat Munchii er een receptconcept van maakt."
        )
    }
    var voiceTranscriptPlaceholder: String {
        localized(
            en: "Your transcript will appear here.",
            nl: "Je transcript verschijnt hier."
        )
    }
    var voicePermissionDenied: String {
        localized(
            en: "Microphone access is needed to record a recipe.",
            nl: "Microfoontoegang is nodig om een recept op te nemen."
        )
    }
    var voiceStartError: String { localized(en: "Couldn't start recording", nl: "Kon opname niet starten") }
    var voiceSaveError: String { localized(en: "Couldn't save recording", nl: "Kon opname niet opslaan") }
    var voiceTranscriptionError: String {
        localized(
            en: "Couldn't transcribe this recording. Try recording again.",
            nl: "Kon deze opname niet omzetten naar tekst. Probeer opnieuw op te nemen."
        )
    }
    var voiceCreateDraftError: String {
        localized(
            en: "Couldn't create a recipe draft from this recording. Try recording again.",
            nl: "Kon geen receptconcept maken van deze opname. Probeer opnieuw op te nemen."
        )
    }
    var voiceRecordingTooShort: String { localized(en: "Recording is too short.", nl: "Opname is te kort.") }
    var voiceTranscriptTooShort: String {
        localized(
            en: "Add a little more detail before creating a recipe draft.",
            nl: "Voeg nog wat meer details toe voordat je een receptconcept maakt."
        )
    }
    var voiceRecordingTooLarge: String { localized(en: "Recording is too large.", nl: "Opname is te groot.") }
    var voiceTryAgain: String { localized(en: "Try recording again", nl: "Probeer opnieuw op te nemen") }
    func voiceDurationLimit(_ minutes: Int) -> String {
        localized(en: "Up to \(minutes) minutes", nl: "Tot \(minutes) minuten")
    }
    func voiceDurationAccessibility(_ duration: String) -> String {
        localized(en: "Recording duration \(duration)", nl: "Opnameduur \(duration)")
    }
    var createTitleCaption: String { localized(en: "A clear, simple name works beautifully.", nl: "Een heldere, eenvoudige naam werkt prachtig.") }
    var createTitlePlaceholder: String { localized(en: "Late summer tomato tart", nl: "Nazomerse tomatentaart") }
    var createPhotosTitle: String { localized(en: "Photos", nl: "Foto's") }
    var createPhotosCaption: String { localized(en: "Attach up to five images from your library or camera.", nl: "Voeg maximaal vijf afbeeldingen toe uit je bibliotheek of camera.") }
    var createIngredientsTitle: String { localized(en: "Ingredients", nl: "Ingrediënten") }
    var createIngredientsCaption: String { localized(en: "Write each ingredient exactly as it belongs in the recipe.", nl: "Schrijf elk ingrediënt precies zoals het in het recept hoort.") }
    var createServingsTitle: String { localized(en: "Servings", nl: "Porties") }
    var createServingsCaption: String { localized(en: "Optional, but helpful when a recipe is meant for a table of two or six.", nl: "Optioneel, maar fijn als een recept bedoeld is voor een tafel van twee of zes.") }
    var createServingsPlaceholder: String { localized(en: "4", nl: "4") }
    func recipeServes(_ count: Int) -> String { localized(en: "Serves \(count)", nl: "Voor \(count) personen") }
    func recipeServesOriginal(_ count: Int) -> String { localized(en: "Originally serves \(count)", nl: "Oorspronkelijk voor \(count) personen") }
    var createAddIngredient: String { localized(en: "Add ingredient", nl: "Ingrediënt toevoegen") }
    var createRemoveIngredient: String { localized(en: "Remove ingredient", nl: "Ingrediënt verwijderen") }
    var createIngredientLinePlaceholder: String { localized(en: "2 large eggs", nl: "2 grote eieren") }
    var createStepsTitle: String { localized(en: "Steps", nl: "Stappen") }
    var createStepsCaption: String { localized(en: "Build the recipe one step at a time, with an optional duration where it helps.", nl: "Bouw het recept stap voor stap op, met een optionele duur waar dat helpt.") }
    var createStepsPlaceholder: String { localized(en: "Warm the oven.\nSeason gently.\nBake until golden at the edges.", nl: "Verwarm de oven.\nKruid rustig.\nBak tot de randjes goudbruin zijn.") }
    func createStepTitle(_ order: Int) -> String { localized(en: "Step \(order)", nl: "Stap \(order)") }
    var createStepInstructionPlaceholder: String { localized(en: "Describe this step", nl: "Beschrijf deze stap") }
    var createStepDurationLabel: String { localized(en: "Duration", nl: "Duur") }
    var createStepDurationPlaceholder: String { localized(en: "10", nl: "10") }
    var createMinutes: String { localized(en: "Minutes", nl: "Minuten") }
    var createAddStep: String { localized(en: "Add step", nl: "Stap toevoegen") }
    var createRemoveStep: String { localized(en: "Remove step", nl: "Stap verwijderen") }
    var publishRecipe: String { localized(en: "Publish Recipe", nl: "Recept publiceren") }
    var createPublishHint: String { localized(en: "Add a title, one ingredient, and one photo to publish.", nl: "Voeg een titel, één ingrediënt en één foto toe om te publiceren.") }
    var createValidationTitle: String { localized(en: "Add a recipe title to continue.", nl: "Voeg een recepttitel toe om verder te gaan.") }
    var createValidationIngredient: String { localized(en: "Add at least one ingredient.", nl: "Voeg minimaal één ingrediënt toe.") }
    var createValidationServings: String { localized(en: "Use a positive number for servings.", nl: "Gebruik een positief getal voor porties.") }
    var createValidationStep: String { localized(en: "Add at least one recipe step.", nl: "Voeg minimaal één receptstap toe.") }
    var createValidationStepDuration: String { localized(en: "Use a positive number for step duration.", nl: "Gebruik een positief getal voor de duur van een stap.") }
    var createValidationImage: String { localized(en: "Add at least one photo.", nl: "Voeg minimaal één foto toe.") }
    var createValidationGeneric: String { localized(en: "Add a few details before publishing.", nl: "Voeg nog een paar details toe voordat je publiceert.") }
    var createPublishPreparingImages: String { localized(en: "Preparing your images...", nl: "Je afbeeldingen voorbereiden...") }
    var createPublishUpload: String { localized(en: "Uploading your dish...", nl: "Je gerecht uploaden...") }
    var createPublishSave: String { localized(en: "Saving your recipe...", nl: "Je recept bewaren...") }
    var createPublishSuccess: String { localized(en: "Recipe added to your feed.", nl: "Recept toegevoegd aan je feed.") }
    var createImagePrepareError: String { localized(en: "We couldn't prepare one of your images. Please try another photo.", nl: "We konden een van je afbeeldingen niet voorbereiden. Probeer een andere foto.") }
    var createImageUploadError: String { localized(en: "We couldn't upload your images. Please try again.", nl: "We konden je afbeeldingen niet uploaden. Probeer het opnieuw.") }
    var createPublishError: String { localized(en: "We couldn't publish this recipe. Please try again.", nl: "We konden dit recept niet publiceren. Probeer het opnieuw.") }
    var addFoodPhotography: String { localized(en: "Add food photography", nl: "Voeg foodfotografie toe") }
    var addMorePhotos: String { localized(en: "Add more photos", nl: "Voeg meer foto's toe") }
    var removePhoto: String { localized(en: "Remove photo", nl: "Verwijder foto") }
    var takePhoto: String { localized(en: "Take Photo", nl: "Maak foto") }
    var chooseFromLibrary: String { localized(en: "Choose from Library", nl: "Kies uit bibliotheek") }
    var photoSourceTitle: String { localized(en: "Add food photography", nl: "Voeg foodfotografie toe") }
    var importSourceTitle: String { localized(en: "Scan a recipe", nl: "Scan een recept") }
    func createPhotoLimitMessage(_ maxSelection: Int) -> String { localized(en: "You can attach up to \(maxSelection) photos.", nl: "Je kunt maximaal \(maxSelection) foto's toevoegen.") }
    var cameraUnavailableMessage: String { localized(en: "Camera isn't available on this device right now.", nl: "De camera is op dit apparaat nu niet beschikbaar.") }
    var cameraPermissionDeniedMessage: String { localized(en: "Allow camera access to take a photo.", nl: "Sta cameratoegang toe om een foto te maken.") }
    var cameraCaptureErrorMessage: String { localized(en: "We couldn't use that photo. Please try again.", nl: "We konden die foto niet gebruiken. Probeer het opnieuw.") }
    var ocrReadingRecipe: String { localized(en: "Reading recipe…", nl: "Recept lezen…") }
    var importStructuringRecipe: String { localized(en: "Creating recipe draft…", nl: "Receptconcept maken…") }
    var importReviewTitle: String { localized(en: "Review imported recipe", nl: "Geïmporteerd recept controleren") }
    var importReviewCaption: String {
        localized(
            en: "A first draft from your scan. Adjust anything that needs a gentler touch.",
            nl: "Een eerste concept van je scan. Pas alles aan wat nog wat aandacht nodig heeft."
        )
    }
    var importWarningsTitle: String { localized(en: "Warnings", nl: "Waarschuwingen") }
    var importUseRecipe: String { localized(en: "Use this recipe", nl: "Gebruik dit recept") }
    var importRecipeFailed: String {
        localized(
            en: "Couldn't create a recipe draft from this photo. Try another image.",
            nl: "Kon geen receptconcept maken van deze foto. Probeer een andere afbeelding."
        )
    }
    var importRecipeAuthenticationRequired: String {
        localized(
            en: "Please sign in again to scan and structure recipes.",
            nl: "Log opnieuw in om recepten te scannen en te structureren."
        )
    }
    var importRecipeAppliedMessage: String {
        localized(
            en: "Recipe draft imported. Review and add photos before publishing.",
            nl: "Receptconcept geïmporteerd. Controleer het en voeg foto's toe voordat je publiceert."
        )
    }
    var importReplaceDraftTitle: String { localized(en: "Replace current draft?", nl: "Huidig concept vervangen?") }
    var importReplaceDraftMessage: String {
        localized(
            en: "This will replace the recipe you are currently editing.",
            nl: "Dit vervangt het recept dat je nu aan het bewerken bent."
        )
    }
    var importReplaceDraftConfirm: String { localized(en: "Replace", nl: "Vervangen") }
    var importNeedsReview: String { localized(en: "Needs review", nl: "Controleren") }
    var importedRecipeLabel: String { localized(en: "Imported recipe", nl: "Geïmporteerd recept") }
    var importRecipeUseFailed: String {
        localized(
            en: "Couldn't use this recipe draft.",
            nl: "Kon dit receptconcept niet gebruiken."
        )
    }
    var importIngredientNamePlaceholder: String { localized(en: "Ingredient", nl: "Ingrediënt") }
    var importIngredientQuantityPlaceholder: String { localized(en: "Qty", nl: "Hoev.") }
    var importIngredientUnitPlaceholder: String { localized(en: "Unit", nl: "Eenheid") }
    var importStepInstructionPlaceholder: String { localized(en: "Describe the step", nl: "Beschrijf de stap") }
    var ocrExtractedTextTitle: String { localized(en: "Extracted text", nl: "Herkende tekst") }
    var ocrExtractedTextCaption: String { localized(en: "Review the recipe exactly as it was read.", nl: "Bekijk het recept precies zoals het is gelezen.") }
    var ocrTryAnotherPhoto: String { localized(en: "Try another photo", nl: "Probeer een andere foto") }
    var ocrCopyText: String { localized(en: "Copy text", nl: "Kopieer tekst") }
    var ocrNoReadableText: String { localized(en: "No readable text found. Try a clearer photo.", nl: "Geen leesbare tekst gevonden. Probeer een duidelijkere foto.") }
    var ocrCouldNotReadRecipe: String { localized(en: "Couldn't create a recipe draft from this photo. Try another image.", nl: "Kon geen receptconcept maken van deze foto. Probeer een andere afbeelding.") }
    var ocrCameraUnavailable: String { localized(en: "Camera is not available on this device.", nl: "Camera is niet beschikbaar op dit apparaat.") }
    var ocrCameraPermissionDenied: String { localized(en: "Camera permission denied.", nl: "Cameratoegang geweigerd.") }

    var profilePosts: String { localized(en: "Posts", nl: "Posts") }
    var profileFollowers: String { localized(en: "Followers", nl: "Volgers") }
    var profileFollowing: String { localized(en: "Following", nl: "Volgend") }
    var editProfile: String { localized(en: "Edit Profile", nl: "Profiel bewerken") }
    var signOut: String { localized(en: "Sign Out", nl: "Uitloggen") }
    var follow: String { localized(en: "Follow", nl: "Volgen") }
    var following: String { localized(en: "Following", nl: "Volgend") }
    var yourRecipes: String { localized(en: "Your Recipes", nl: "Jouw recepten") }
    var yourRecipesCaption: String { localized(en: "A personal timeline of dishes you have published.", nl: "Een persoonlijke tijdlijn van gerechten die je hebt gepubliceerd.") }
    var profileEmptyTitle: String { localized(en: "No recipes yet", nl: "Nog geen recepten") }
    var profileEmptyMessage: String { localized(en: "Once you publish a dish, it will live here.", nl: "Zodra je een gerecht publiceert, leeft het hier verder.") }
    var profileBioFallback: String { localized(en: "A quiet place for your recipes and kitchen notes.", nl: "Een rustige plek voor je recepten en keukennotities.") }
    var profileDeleteTitle: String { localized(en: "Delete recipe?", nl: "Recept verwijderen?") }
    var profileDeleteMessage: String { localized(en: "This will permanently remove this post from Munchii.", nl: "Dit verwijdert deze post permanent uit Munchii.") }
    var profileDeleteMenu: String { localized(en: "Delete recipe", nl: "Recept verwijderen") }
    var profileDeletePermissionError: String { localized(en: "Only the author can remove this recipe.", nl: "Alleen de maker kan dit recept verwijderen.") }
    var profileDeleteError: String { localized(en: "Couldn't delete this recipe right now.", nl: "We konden dit recept nu niet verwijderen.") }
    var profileConnectionError: String { localized(en: "Couldn't update this connection right now.", nl: "We konden deze verbinding nu niet bijwerken.") }
    var profileLoadError: String { localized(en: "Couldn't load your recipes right now.", nl: "We konden je recepten nu niet laden.") }
    var profileRemoteLoadError: String { localized(en: "Couldn't load this profile right now.", nl: "We konden dit profiel nu niet laden.") }
    var profileCookedTitle: String { localized(en: "Cooked", nl: "Gekookt") }
    var profileCookedCaption: String { localized(en: "Recipes you made and brought back to the table.", nl: "Recepten die je hebt gemaakt en weer op tafel bracht.") }
    var profileCookedEmptyTitle: String { localized(en: "Nothing cooked yet", nl: "Nog niets gekookt") }
    var profileCookedEmptyMessage: String { localized(en: "Recipes you finish will gather here quietly.", nl: "Recepten die je afrondt verzamelen zich hier rustig.") }

    var editProfileTitle: String { localized(en: "Edit Profile", nl: "Profiel bewerken") }
    var editProfileSectionTitle: String { localized(en: "Public Profile", nl: "Publiek profiel") }
    var editProfileSectionCaption: String { localized(en: "Keep this simple and true to your kitchen.", nl: "Houd het eenvoudig en trouw aan jouw keuken.") }
    var editDisplayName: String { localized(en: "Display name", nl: "Weergavenaam") }
    var editBioPlaceholder: String { localized(en: "A short note about your cooking style, rituals, or favorite table.", nl: "Een korte noot over je kookstijl, rituelen of favoriete tafel.") }
    var editSaveProfile: String { localized(en: "Save Profile", nl: "Profiel bewaren") }
    var editLanguageTitle: String { localized(en: "Language", nl: "Taal") }
    var editLanguageCaption: String { localized(en: "Switch the app language at any time.", nl: "Wissel de app-taal op elk moment.") }
    var editValidationDisplayName: String { localized(en: "Add a display name to continue.", nl: "Voeg een weergavenaam toe om verder te gaan.") }
    var editSaveError: String { localized(en: "We couldn't save your profile. Please try again.", nl: "We konden je profiel niet bewaren. Probeer het opnieuw.") }
    var editLanguageSaveError: String { localized(en: "We couldn't update your language right now.", nl: "We konden je taal nu niet bijwerken.") }

    var postIngredients: String { localized(en: "Ingredients", nl: "Ingrediënten") }
    var postOptions: String { localized(en: "Post options", nl: "Postopties") }
    var postLikeRecipe: String { localized(en: "Like recipe", nl: "Like recept") }
    var postUnlikeRecipe: String { localized(en: "Unlike recipe", nl: "Unlike recept") }
    var postViewComments: String { localized(en: "View comments", nl: "Bekijk reacties") }
    var postViewRecipe: String { localized(en: "View recipe", nl: "Bekijk recept") }
    var postViewRecipeDetails: String { localized(en: "View recipe details", nl: "Bekijk receptdetails") }
    var cookedFromLabel: String { localized(en: "Cooked from", nl: "Gekookt van") }
    var cookedBadge: String { localized(en: "Cooked", nl: "Gekookt") }
    func cookedFromByline(_ username: String) -> String { localized(en: "by \(username)", nl: "door \(username)") }
    var cookedFromOpenError: String { localized(en: "Couldn't open the original recipe right now.", nl: "We konden het originele recept nu niet openen.") }
    var cookModeStart: String { localized(en: "Start cooking", nl: "Begin met koken") }
    var cookModeCaption: String { localized(en: "Move through the recipe one calm step at a time.", nl: "Ga stap voor stap rustig door het recept.") }
    var cookModePrevious: String { localized(en: "Previous", nl: "Vorige") }
    var cookModeNext: String { localized(en: "Next", nl: "Volgende") }
    var cookModeFinish: String { localized(en: "Finish cooking", nl: "Koken afronden") }
    var cookModeDecreaseServings: String { localized(en: "Decrease servings", nl: "Minder porties") }
    var cookModeIncreaseServings: String { localized(en: "Increase servings", nl: "Meer porties") }
    var cookCompletionTitle: String { localized(en: "How did it turn out?", nl: "Hoe is het geworden?") }
    var cookCompletionShare: String { localized(en: "Share your result", nl: "Deel je resultaat") }
    var cookCompletionSkip: String { localized(en: "Skip", nl: "Overslaan") }
    var cookedResultPhotosTitle: String { localized(en: "Your finished dish", nl: "Je gerecht") }
    var cookedResultPhotosCaption: String { localized(en: "Add a fresh photo from the table.", nl: "Voeg een verse foto van tafel toe.") }
    var cookedResultCaptionTitle: String { localized(en: "Caption", nl: "Bijschrift") }
    var cookedResultCaptionCaption: String { localized(en: "Optional notes about how it turned out.", nl: "Optionele notities over hoe het geworden is.") }
    var cookedResultCaptionPlaceholder: String { localized(en: "A little more lemon, a little less hurry.", nl: "Iets meer citroen, iets minder haast.") }
    var cookedResultPublish: String { localized(en: "Share cooked result", nl: "Deel gekookt resultaat") }
    var cookedResultValidationImage: String { localized(en: "Add at least one photo of the finished dish.", nl: "Voeg minimaal één foto van het eindresultaat toe.") }
    var cookedResultPublishError: String { localized(en: "Couldn't share your result right now.", nl: "We konden je resultaat nu niet delen.") }
    var cookedTrackingError: String { localized(en: "Couldn't update your cooked recipes right now.", nl: "We konden je gekookte recepten nu niet bijwerken.") }
    var loadingRecipePost: String { localized(en: "Loading recipe post", nl: "Receptpost laden") }
    var recipeImagePlaceholder: String { localized(en: "Recipe image placeholder", nl: "Plaatsaanduiding voor receptafbeelding") }
    func avatarLabel(for initials: String) -> String {
        localized(en: "Avatar for \(initials)", nl: "Avatar voor \(initials)")
    }
    var recipePhoto: String { localized(en: "Recipe photo", nl: "Receptfoto") }
    var loadingImage: String { localized(en: "Loading image", nl: "Afbeelding laden") }
    var imageUnavailable: String { localized(en: "Image unavailable", nl: "Afbeelding niet beschikbaar") }

    var recipeTitle: String { localized(en: "Recipe", nl: "Recept") }
    var recipeIngredientsTitle: String { localized(en: "Ingredients", nl: "Ingrediënten") }
    var recipeStepsTitle: String { localized(en: "Steps", nl: "Bereidingswijze") }
    func recipeDurationMinutes(_ count: Int) -> String {
        let englishUnit = count == 1 ? "min" : "min"
        let dutchUnit = count == 1 ? "min" : "min"
        return localized(en: "\(count) \(englishUnit)", nl: "\(count) \(dutchUnit)")
    }
    var notesTitle: String { localized(en: "Notes", nl: "Notities") }
    var notesCaption: String { localized(en: "Thoughtful questions and small observations from the table.", nl: "Aandachtige vragen en kleine observaties van tafel.") }
    var notesLoading: String { localized(en: "Loading notes...", nl: "Notities laden...") }
    var notesEmptyTitle: String { localized(en: "No notes yet", nl: "Nog geen notities") }
    var notesEmptyMessage: String { localized(en: "Be the first to leave a thoughtful comment on this recipe.", nl: "Wees de eerste die een aandachtige reactie op dit recept achterlaat.") }
    var commentsLoadError: String { localized(en: "Couldn't load comments right now.", nl: "We konden reacties nu niet laden.") }
    func commentLimitMessage(_ limit: Int) -> String {
        localized(en: "Keep comments under \(limit) characters.", nl: "Houd reacties onder \(limit) tekens.")
    }
    var commentAddError: String { localized(en: "Couldn't add your comment right now.", nl: "We konden je reactie nu niet toevoegen.") }
    var likeRequiresSignIn: String { localized(en: "Sign in to like recipes.", nl: "Log in om recepten te liken.") }
    var addNotePlaceholder: String { localized(en: "Add a note", nl: "Voeg een notitie toe") }
    var addCommentAccessibility: String { localized(en: "Add comment", nl: "Reactie toevoegen") }

    var notificationsTitle: String { localized(en: "Updates", nl: "Updates") }
    var notificationsHeaderTitle: String { localized(en: "Quiet updates", nl: "Rustige updates") }
    var notificationsHeaderSubtitle: String { localized(en: "Follows, notes, and small signs that people are cooking along with you.", nl: "Volgers, notities en kleine tekenen dat mensen met je meekoken.") }
    var notificationsToday: String { localized(en: "Today", nl: "Vandaag") }
    var notificationsEarlier: String { localized(en: "Earlier", nl: "Eerder") }
    var notificationsEmptyTitle: String { localized(en: "No updates yet", nl: "Nog geen updates") }
    var notificationsEmptyMessage: String { localized(en: "When people interact with your dishes, it will show here.", nl: "Wanneer mensen reageren op je gerechten, verschijnt dat hier.") }
    var notificationsMarkRead: String { localized(en: "Mark Read", nl: "Markeer gelezen") }
    var notificationsLoadError: String { localized(en: "Couldn't load updates right now.", nl: "We konden updates nu niet laden.") }
    var notificationUpdateError: String { localized(en: "Couldn't update that notification right now.", nl: "We konden die melding nu niet bijwerken.") }
    var notificationsBulkUpdateError: String { localized(en: "Couldn't update notifications right now.", nl: "We konden meldingen nu niet bijwerken.") }
    var unreadLabel: String { localized(en: "Unread", nl: "Ongelezen") }
    var readLabel: String { localized(en: "Read", nl: "Gelezen") }

    func notificationMessage(type: AppNotificationType, actorName: String) -> String {
        switch type {
        case .follow:
            return localized(en: "\(actorName) followed you", nl: "\(actorName) volgt je nu")
        case .like:
            return localized(en: "\(actorName) liked your dish", nl: "\(actorName) vond je gerecht leuk")
        case .comment:
            return localized(en: "\(actorName) commented on your recipe", nl: "\(actorName) reageerde op je recept")
        }
    }

    func relativeTimestamp(since date: Date) -> String {
        let seconds = max(0, Int(Date().timeIntervalSince(date)))
        let minutes = seconds / 60
        let hours = minutes / 60
        let days = hours / 24

        if minutes < 5 {
            return localized(en: "Just now", nl: "Net nu")
        }

        if minutes < 60 {
            return localized(en: "\(minutes)m ago", nl: "\(minutes)m geleden")
        }

        if hours < 24 {
            return localized(en: "\(hours)h ago", nl: "\(hours)u geleden")
        }

        if days == 1 {
            return localized(en: "Yesterday", nl: "Gisteren")
        }

        return localized(en: "\(days)d ago", nl: "\(days)d geleden")
    }

    private func localized(en: String, nl: String) -> String {
        switch language {
        case .english:
            return en
        case .dutch:
            return nl
        }
    }
}
