import Foundation

public final class SharedSettings {
    public static let appGroupID = "group.com.ikeyboard.shared"
    public static let shared = SharedSettings()

    private enum Keys {
        static let themeStyle = "ikeyboard.themeStyle"
        static let soundEnabled = "ikeyboard.soundEnabled"
        static let soundVolume = "ikeyboard.soundVolume"
        static let bellOnReturn = "ikeyboard.bellOnReturn"
        static let hapticEnabled = "ikeyboard.hapticEnabled"
        static let telexEnabled = "ikeyboard.telexEnabled"
        static let autoCaptureClipboardOnOpen = "ikeyboard.autoCaptureClipboardOnOpen"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults? = UserDefaults(suiteName: SharedSettings.appGroupID)) {
        self.defaults = defaults ?? .standard
    }

    public var themeStyle: KeyboardThemeStyle {
        get {
            guard let raw = defaults.string(forKey: Keys.themeStyle),
                  let style = KeyboardThemeStyle(rawValue: raw) else {
                return .coolSilver
            }
            return style
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.themeStyle) }
    }

    public var soundEnabled: Bool {
        get { defaults.object(forKey: Keys.soundEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.soundEnabled) }
    }

    public var soundVolume: Float {
        get {
            let stored = defaults.object(forKey: Keys.soundVolume) as? Float ?? 0.78
            return min(1.0, max(0.0, stored))
        }
        set { defaults.set(min(1.0, max(0.0, newValue)), forKey: Keys.soundVolume) }
    }

    public var bellOnReturn: Bool {
        get { defaults.object(forKey: Keys.bellOnReturn) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.bellOnReturn) }
    }

    public var hapticEnabled: Bool {
        get { defaults.object(forKey: Keys.hapticEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.hapticEnabled) }
    }

    public var telexEnabled: Bool {
        get { defaults.object(forKey: Keys.telexEnabled) as? Bool ?? false }
        set { defaults.set(newValue, forKey: Keys.telexEnabled) }
    }

    /// When enabled, opening the Clipboard panel checks UIPasteboard.general.string automatically.
    /// Defaults to false so iOS 16+ never displays unexpected paste banners until the user taps "+ Lưu clipboard".
    public var autoCaptureClipboardOnOpen: Bool {
        get { defaults.object(forKey: Keys.autoCaptureClipboardOnOpen) as? Bool ?? false }
        set { defaults.set(newValue, forKey: Keys.autoCaptureClipboardOnOpen) }
    }
}
