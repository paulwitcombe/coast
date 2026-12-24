import SwiftUI

enum CoastTheme {
    static let background = Color(red: 0.102, green: 0.106, blue: 0.149)      // #1a1b26
    static let backgroundDeep = Color(red: 0.086, green: 0.086, blue: 0.118)  // #16161e
    static let foreground = Color(red: 0.663, green: 0.694, blue: 0.839)      // #a9b1d6
    static let muted = Color(red: 0.337, green: 0.373, blue: 0.537)           // #565f89
    static let accent = Color(red: 0.478, green: 0.635, blue: 0.969)          // #7aa2f7
    static let sea = Color(red: 0.267, green: 0.616, blue: 0.671)             // #449dab
    static let gold = Color(red: 0.878, green: 0.686, blue: 0.408)            // #e0af68
    static let blueHour = Color(red: 0.478, green: 0.635, blue: 0.969)        // #7aa2f7
    static let urgent = Color(red: 0.969, green: 0.463, blue: 0.557)          // #f7768e
    static let card = Color(red: 0.125, green: 0.129, blue: 0.180)
    static let line = Color(red: 0.220, green: 0.227, blue: 0.310)

    static func temperature(_ celsius: Double?) -> Color {
        guard let celsius else { return muted }
        switch celsius {
        case ..<4: return Color(red: 0.478, green: 0.635, blue: 0.969)
        case ..<10: return sea
        case ..<16: return foreground
        case ..<22: return gold
        default: return Color(red: 0.980, green: 0.549, blue: 0.361)
        }
    }
}

extension Font {
    static func coastMono(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .monospaced).weight(weight)
    }

    static func coastMono(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}
