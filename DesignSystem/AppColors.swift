import SwiftUI

enum AppColors {
    static let background = Color.cream
    static let surface = Color.white
    static let elevatedSurface = Color.creamSoft
    static let primary = Color.munchiiGreen
    static let primaryPressed = Color.greenDeep
    static let greenSoft = Color.greenSoft
    static let creamSoft = Color.creamSoft
    static let accent = Color.sunYellow
    static let accentWarm = Color.sunYellow
    static let accentRed = Color.chiliRed
    static let textPrimary = Color.ink
    static let textSecondary = Color.inkSoft
    static let textTertiary = Color.inkMuted
    static let divider = Color.line
    static let mutedGreen = Color.greenSoft
    static let mutedClay = Color(red: 0.98, green: 0.91, blue: 0.85)
    static let mutedGold = Color(red: 0.98, green: 0.93, blue: 0.74)
    static let mutedFig = Color(red: 0.96, green: 0.89, blue: 0.88)
}

extension Color {
    static let munchiiGreen = Color("MunchiiGreen")
    static let greenDeep = Color("GreenDeep")
    static let greenSoft = Color("GreenSoft")
    static let cream = Color("Cream")
    static let creamSoft = Color("CreamSoft")
    static let sunYellow = Color("SunYellow")
    static let chiliRed = Color("ChiliRed")
    static let ink = Color("Ink")
    static let inkSoft = Color("InkSoft")
    static let inkMuted = Color("InkMuted")
    static let line = Color("Line")

    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

extension RecipeImageTheme {
    var backgroundColor: Color {
        switch self {
        case .garden:
            return Color(red: 0.88, green: 0.96, blue: 0.89)
        case .hearth:
            return AppColors.mutedClay
        case .citrus:
            return AppColors.mutedGold
        case .grain:
            return AppColors.creamSoft
        case .berry:
            return AppColors.mutedFig
        case .broth:
            return Color(red: 0.96, green: 0.86, blue: 0.75)
        case .pastry:
            return Color(red: 0.98, green: 0.89, blue: 0.76)
        case .market:
            return Color(red: 0.87, green: 0.92, blue: 0.84)
        }
    }

    var accentColor: Color {
        switch self {
        case .garden:
            return AppColors.primary
        case .hearth:
            return AppColors.accentRed
        case .citrus:
            return AppColors.accentWarm
        case .grain:
            return AppColors.textSecondary
        case .berry:
            return AppColors.accentRed
        case .broth:
            return AppColors.accentRed
        case .pastry:
            return AppColors.accentWarm
        case .market:
            return AppColors.primary
        }
    }

    var symbolName: String {
        switch self {
        case .garden:
            return "leaf"
        case .hearth:
            return "flame"
        case .citrus:
            return "sun.max"
        case .grain:
            return "circle.grid.cross"
        case .berry:
            return "seal"
        case .broth:
            return "drop"
        case .pastry:
            return "birthday.cake"
        case .market:
            return "basket"
        }
    }
}
