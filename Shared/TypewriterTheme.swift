import UIKit

public enum KeyboardThemeStyle: String, CaseIterable, Codable {
    case coolSilver
    case darkmatter
    case followSystem

    public var displayName: String {
        switch self {
        case .coolSilver: return "Classic Silver (@soybonjour)"
        case .darkmatter: return "Darkmatter"
        case .followSystem: return "Theo hệ thống"
        }
    }
}

public struct TypewriterPalette {
    // Tray & Suggestion Bar
    public let trayTop: UIColor
    public let trayBottom: UIColor
    public let trayTopHighlight: UIColor
    public let suggestionDivider: UIColor
    public let suggestionText: UIColor
    public let suggestionActivePill: UIColor
    public let suggestionActiveText: UIColor
    public let toolbarIcon: UIColor
    public let toolbarChipFill: UIColor

    // Mechanical Rod Rig
    public let rodHighlight: UIColor
    public let rodMid: UIColor
    public let rodShadow: UIColor
    public let hingeSlotDark: UIColor
    public let hingeRing: UIColor
    public let crossbarColor: UIColor

    // Standard Keycap
    public let keyOuterBezelTop: UIColor
    public let keyOuterBezelBottom: UIColor
    public let keyInnerRimDark: UIColor
    public let keyFaceTop: UIColor
    public let keyFaceBottom: UIColor
    public let keyLegend: UIColor
    public let keySubLegend: UIColor
    public let keyDropShadow: UIColor

    // Pressed Keycap (matching 'Y' in Post 2)
    public let keyPressedFaceTop: UIColor
    public let keyPressedFaceBottom: UIColor
    public let keyPressedLegend: UIColor

    // Active Shift / Caps indicator
    public let keyShiftActiveFaceTop: UIColor
    public let keyShiftActiveFaceBottom: UIColor

    // Signature Red Backspace Pill
    public let backspaceFaceTop: UIColor
    public let backspaceFaceBottom: UIColor
    public let backspacePressedTop: UIColor
    public let backspacePressedBottom: UIColor
    public let backspaceBezel: UIColor
    public let backspaceIcon: UIColor

    // Clipboard & Quick Menu Panel
    public let panelCardFill: UIColor
    public let panelCardBorder: UIColor
    public let panelPrimaryText: UIColor
    public let panelSecondaryText: UIColor
    public let panelAccent: UIColor

    public static let coolSilver = TypewriterPalette(
        trayTop: UIColor(hex: 0xE5E7EB),
        trayBottom: UIColor(hex: 0xE0E2E7),
        trayTopHighlight: UIColor(white: 1.0, alpha: 0.72),
        suggestionDivider: UIColor(hex: 0xC6C9D0),
        suggestionText: UIColor(hex: 0x3C3F46),
        suggestionActivePill: UIColor(hex: 0xD3D6DD),
        suggestionActiveText: UIColor(hex: 0x1D1F24),
        toolbarIcon: UIColor(hex: 0x5A5E66),
        toolbarChipFill: UIColor(hex: 0xD6D9DF),

        rodHighlight: UIColor(hex: 0x9FA4AD),
        rodMid: UIColor(hex: 0x52565E),
        rodShadow: UIColor(hex: 0x26282D),
        hingeSlotDark: UIColor(hex: 0x1C1E22),
        hingeRing: UIColor(hex: 0x6F747D),
        crossbarColor: UIColor(hex: 0x3E4148),

        keyOuterBezelTop: UIColor(hex: 0x7A7E86),
        keyOuterBezelBottom: UIColor(hex: 0xC7CBD2),
        keyInnerRimDark: UIColor(hex: 0x9AA0A8),
        keyFaceTop: UIColor(hex: 0xFFFFFF),
        keyFaceBottom: UIColor(hex: 0xE8EAEE),
        keyLegend: UIColor(hex: 0x1E2024),
        keySubLegend: UIColor(hex: 0x676B73),
        keyDropShadow: UIColor(white: 0.0, alpha: 0.34),

        keyPressedFaceTop: UIColor(hex: 0xA8ADB6),
        keyPressedFaceBottom: UIColor(hex: 0x9499A3),
        keyPressedLegend: UIColor(hex: 0x191B1F),

        keyShiftActiveFaceTop: UIColor(hex: 0xDDE1E8),
        keyShiftActiveFaceBottom: UIColor(hex: 0xC5CAD3),

        backspaceFaceTop: UIColor(hex: 0xE3362C),
        backspaceFaceBottom: UIColor(hex: 0xC02018),
        backspacePressedTop: UIColor(hex: 0xB82118),
        backspacePressedBottom: UIColor(hex: 0x911711),
        backspaceBezel: UIColor(hex: 0x5E626A),
        backspaceIcon: UIColor(hex: 0x1F0908),

        panelCardFill: UIColor(hex: 0xF5F6F8),
        panelCardBorder: UIColor(hex: 0xC9CDD5),
        panelPrimaryText: UIColor(hex: 0x1D1F24),
        panelSecondaryText: UIColor(hex: 0x686C74),
        panelAccent: UIColor(hex: 0xD92D20)
    )

    public static let darkmatter = TypewriterPalette(
        trayTop: UIColor(hex: 0x1B1D20),
        trayBottom: UIColor(hex: 0x121316),
        trayTopHighlight: UIColor(white: 1.0, alpha: 0.12),
        suggestionDivider: UIColor(hex: 0x33363C),
        suggestionText: UIColor(hex: 0xC9CDD4),
        suggestionActivePill: UIColor(hex: 0x2C2F35),
        suggestionActiveText: UIColor(hex: 0xF4F5F7),
        toolbarIcon: UIColor(hex: 0xA8ADB6),
        toolbarChipFill: UIColor(hex: 0x2A2D33),

        rodHighlight: UIColor(hex: 0x6E737C),
        rodMid: UIColor(hex: 0x35383E),
        rodShadow: UIColor(hex: 0x0B0C0E),
        hingeSlotDark: UIColor(hex: 0x070809),
        hingeRing: UIColor(hex: 0x555962),
        crossbarColor: UIColor(hex: 0x2A2D33),

        keyOuterBezelTop: UIColor(hex: 0x7A7F88),
        keyOuterBezelBottom: UIColor(hex: 0x35383F),
        keyInnerRimDark: UIColor(hex: 0x151619),
        keyFaceTop: UIColor(hex: 0x2C2F34),
        keyFaceBottom: UIColor(hex: 0x191B1E),
        keyLegend: UIColor(hex: 0xF2F3F5),
        keySubLegend: UIColor(hex: 0x8F949E),
        keyDropShadow: UIColor(white: 0.0, alpha: 0.65),

        keyPressedFaceTop: UIColor(hex: 0x454952),
        keyPressedFaceBottom: UIColor(hex: 0x32353C),
        keyPressedLegend: UIColor(hex: 0xFFFFFF),

        keyShiftActiveFaceTop: UIColor(hex: 0x494E58),
        keyShiftActiveFaceBottom: UIColor(hex: 0x343840),

        backspaceFaceTop: UIColor(hex: 0xD93228),
        backspaceFaceBottom: UIColor(hex: 0xA81C15),
        backspacePressedTop: UIColor(hex: 0xA81E17),
        backspacePressedBottom: UIColor(hex: 0x7D140E),
        backspaceBezel: UIColor(hex: 0x686C75),
        backspaceIcon: UIColor(hex: 0xFDECEC),

        panelCardFill: UIColor(hex: 0x24272B),
        panelCardBorder: UIColor(hex: 0x3A3E46),
        panelPrimaryText: UIColor(hex: 0xF2F3F5),
        panelSecondaryText: UIColor(hex: 0x999EA8),
        panelAccent: UIColor(hex: 0xF2A65A)
    )

    public static func resolve(style: KeyboardThemeStyle, isDarkInterface: Bool) -> TypewriterPalette {
        switch style {
        case .coolSilver:
            return .coolSilver
        case .darkmatter:
            return .darkmatter
        case .followSystem:
            return isDarkInterface ? .darkmatter : .coolSilver
        }
    }
}

public extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
