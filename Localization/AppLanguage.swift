import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case english = "en"
    case dutch = "nl"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .dutch:
            return "Nederlands"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .english:
            return "en"
        case .dutch:
            return "nl"
        }
    }

    static func deviceDefault() -> AppLanguage {
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? ""
        return preferred.hasPrefix("nl") ? .dutch : .english
    }

    static func storedOrDeviceDefault(userDefaults: UserDefaults = .standard) -> AppLanguage {
        if let rawValue = userDefaults.string(forKey: AppLanguageStorage.key),
           let language = AppLanguage(rawValue: rawValue) {
            return language
        }

        return deviceDefault()
    }
}

enum AppLanguageStorage {
    static let key = "plated.selectedLanguage"
}
