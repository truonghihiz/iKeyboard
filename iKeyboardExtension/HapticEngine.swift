import UIKit

public enum HapticKind {
    case letter
    case modifier
    case space
    case returnKey
    case clipboard
}

public final class HapticEngine {
    private let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)

    public init() {}

    public func prepare() {
        lightGenerator.prepare()
        mediumGenerator.prepare()
        rigidGenerator.prepare()
    }

    public func fire(_ kind: HapticKind, hasFullAccess: Bool, settings: SharedSettings = .shared) {
        guard hasFullAccess, settings.hapticEnabled else { return }
        switch kind {
        case .letter:
            lightGenerator.impactOccurred(intensity: 0.85)
            lightGenerator.prepare()
        case .modifier:
            rigidGenerator.impactOccurred(intensity: 0.72)
            rigidGenerator.prepare()
        case .space, .returnKey:
            mediumGenerator.impactOccurred(intensity: 0.92)
            mediumGenerator.prepare()
        case .clipboard:
            lightGenerator.impactOccurred(intensity: 0.65)
            lightGenerator.prepare()
        }
    }
}
