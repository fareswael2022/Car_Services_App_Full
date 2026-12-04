import SwiftUI

/// Colours from Design_Tokens/Design_Tokens.json (identical to Android `CarColors`).
enum CarColors {
    static let navy = Color(hex: 0x0B2545)
    static let navyInk = Color(hex: 0x0B1B2E)
    static let teal = Color(hex: 0x0E8A86)
    static let tealDark = Color(hex: 0x08534F)
    static let tealLight = Color(hex: 0xDDF2F1)
    static let tealGlow = Color(hex: 0x7FD3CF)
    static let amber = Color(hex: 0xF2B544)
    static let orange = Color(hex: 0xE8833A)
    static let orangeDark = Color(hex: 0x8A3D0C)
    static let orangeLight = Color(hex: 0xFFE9D8)
    static let blueLight = Color(hex: 0xCFE0F1)
    static let blueTint = Color(hex: 0xDCE7F3)
    static let background = Color(hex: 0xF3F6FA)
    static let surface = Color(hex: 0xFFFFFF)
    static let textSecondary = Color(hex: 0x5A6B7D)
    static let textTertiary = Color(hex: 0x3E5368)
    static let outline = Color(hex: 0x8A9AAD)
    static let divider = Color(hex: 0xE3E9EF)
    static let onNavyMuted = Color(hex: 0xC9D6E5)

    /// Deep navy used at the end of hero gradients and dark action bars.
    static let navyDeep = Color(hex: 0x071A30)

    // Status colours never change per station (design note "Language & station branding")
    static let statusRepaired = teal
    static let statusReplaced = navy
    static let statusAttention = orange

    /// Hairline border used by glass surfaces (Navy at 7 %).
    static let hairline = navy.opacity(0.07)
}

extension Color {
    /// `Color(hex: 0x0B2545)` - same notation as Compose `Color(0xFF0B2545)`.
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}
