import SwiftUI

enum AppTypography {
    static let hero = Font.munchiiDisplay(size: 42)
    static let largeTitle = Font.munchiiDisplay(size: 34)
    static let title = Font.munchiiDisplay(size: 28)
    static let sectionTitle = Font.munchiiDisplay(size: 24)
    static let cardTitle = Font.munchiiDisplay(size: 26)
    static let body = Font.system(.body, design: .default)
    static let bodyEmphasis = Font.system(.body, design: .default).weight(.semibold)
    static let caption = Font.system(.caption, design: .default)
    static let captionEmphasis = Font.system(.caption, design: .default).weight(.semibold)
    static let statNumber = Font.munchiiDisplay(size: 32)
}

extension View {
    func appText(_ font: Font, color: Color = AppColors.textPrimary, lineSpacing: CGFloat = 3) -> some View {
        self
            .font(font)
            .foregroundStyle(color)
            .lineSpacing(lineSpacing)
    }
}

extension Font {
    static func munchiiDisplay(size: CGFloat) -> Font {
        .custom("InstrumentSerif-Italic", size: size, relativeTo: .title)
    }
}
