import CoreGraphics
import Foundation

public enum KeyboardPage: Equatable {
    case letters
    case numbers
    case symbols
}

public enum ShiftState: Equatable {
    case lowercased
    case shifted
    case capsLock
}

public enum KeyKind: Equatable {
    case character
    case shift
    case backspace
    case modeNumbers
    case modeLetters
    case modeSymbols
    case emoji
    case space
    case returnKey
    case decimal
}

public struct KeySpec: Equatable {
    public let id: String
    public let label: String
    public let subLabel: String?
    public let output: String?
    public let kind: KeyKind
    public let weight: CGFloat
    public let isPill: Bool

    public init(
        id: String? = nil,
        label: String,
        subLabel: String? = nil,
        output: String? = nil,
        kind: KeyKind = .character,
        weight: CGFloat = 1.0,
        isPill: Bool = false
    ) {
        self.id = id ?? "\(kind)-\(label)"
        self.label = label
        self.subLabel = subLabel
        self.output = output ?? (kind == .character || kind == .decimal ? label : nil)
        self.kind = kind
        self.weight = weight
        self.isPill = isPill
    }
}

public enum KeyLayout {
    public static func rows(for page: KeyboardPage, shiftState: ShiftState) -> [[KeySpec]] {
        switch page {
        case .letters:
            let upper = (shiftState != .lowercased)
            func charKey(_ ch: String) -> KeySpec {
                let out = upper ? ch.uppercased() : ch.lowercased()
                // Per @soybonjour Post 2, keycaps display crisp classic uppercase serif legends
                // while emitting lowercase or uppercase based on shift state.
                return KeySpec(id: "char-\(ch)", label: ch.uppercased(), output: out, kind: .character, weight: 1.0, isPill: false)
            }
            return [
                ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"].map(charKey),
                ["A", "S", "D", "F", "G", "H", "J", "K", "L"].map(charKey),
                [KeySpec(id: "shift", label: "⇧", kind: .shift, weight: 1.52, isPill: true)]
                    + ["Z", "X", "C", "V", "B", "N", "M"].map(charKey)
                    + [KeySpec(id: "backspace", label: "⌫", kind: .backspace, weight: 1.52, isPill: true)],
                [
                    KeySpec(id: "123", label: "123", kind: .modeNumbers, weight: 1.38, isPill: true),
                    KeySpec(id: "emoji", label: "☺", kind: .emoji, weight: 1.02, isPill: false),
                    KeySpec(id: "space", label: "", output: " ", kind: .space, weight: 4.55, isPill: true),
                    KeySpec(id: "return", label: "↵", output: "\n", kind: .returnKey, weight: 2.35, isPill: true),
                ],
            ]

        case .numbers:
            func symKey(_ ch: String) -> KeySpec {
                KeySpec(id: "num-\(ch)", label: ch, output: ch, kind: .character, weight: 1.0, isPill: false)
            }
            return [
                ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"].map(symKey),
                ["-", "/", ":", ";", "(", ")", "$", "@", "\""].map(symKey),
                [KeySpec(id: "sym", label: "#+=", kind: .modeSymbols, weight: 1.52, isPill: true)]
                    + [".", ",", "&", "?", "!", "`", "'"].map(symKey)
                    + [KeySpec(id: "backspace", label: "⌫", kind: .backspace, weight: 1.52, isPill: true)],
                [
                    KeySpec(id: "abc", label: "ABC", kind: .modeLetters, weight: 1.38, isPill: true),
                    KeySpec(id: "emoji", label: "☺", kind: .emoji, weight: 1.02, isPill: false),
                    KeySpec(id: "space", label: "", output: " ", kind: .space, weight: 4.55, isPill: true),
                    KeySpec(id: "return", label: "↵", output: "\n", kind: .returnKey, weight: 2.35, isPill: true),
                ],
            ]

        case .symbols:
            func symKey(_ ch: String) -> KeySpec {
                KeySpec(id: "sym2-\(ch)", label: ch, output: ch, kind: .character, weight: 1.0, isPill: false)
            }
            return [
                ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="].map(symKey),
                ["_", "\\", "|", "~", "<", ">", "€", "£", "¥"].map(symKey),
                [KeySpec(id: "num-back", label: "123", kind: .modeNumbers, weight: 1.52, isPill: true)]
                    + [".", ",", "?", "!", "'", "•", "₫"].map(symKey)
                    + [KeySpec(id: "backspace", label: "⌫", kind: .backspace, weight: 1.52, isPill: true)],
                [
                    KeySpec(id: "abc", label: "ABC", kind: .modeLetters, weight: 1.38, isPill: true),
                    KeySpec(id: "emoji", label: "☺", kind: .emoji, weight: 1.02, isPill: false),
                    KeySpec(id: "space", label: "", output: " ", kind: .space, weight: 4.55, isPill: true),
                    KeySpec(id: "return", label: "↵", output: "\n", kind: .returnKey, weight: 2.35, isPill: true),
                ],
            ]
        }
    }

    /// 3x4 mechanical typewriter numpad matching @soybonjour Post 1 (Dec 18, 2026).
    public static let numpadRows: [[KeySpec]] = [
        [
            KeySpec(id: "np-1", label: "1", subLabel: "", output: "1", kind: .character),
            KeySpec(id: "np-2", label: "2", subLabel: "ABC", output: "2", kind: .character),
            KeySpec(id: "np-3", label: "3", subLabel: "DEF", output: "3", kind: .character),
        ],
        [
            KeySpec(id: "np-4", label: "4", subLabel: "GHI", output: "4", kind: .character),
            KeySpec(id: "np-5", label: "5", subLabel: "JKL", output: "5", kind: .character),
            KeySpec(id: "np-6", label: "6", subLabel: "MNO", output: "6", kind: .character),
        ],
        [
            KeySpec(id: "np-7", label: "7", subLabel: "PQRS", output: "7", kind: .character),
            KeySpec(id: "np-8", label: "8", subLabel: "TUV", output: "8", kind: .character),
            KeySpec(id: "np-9", label: "9", subLabel: "WXYZ", output: "9", kind: .character),
        ],
        [
            KeySpec(id: "np-dot", label: ".", subLabel: nil, output: ".", kind: .decimal),
            KeySpec(id: "np-0", label: "0", subLabel: nil, output: "0", kind: .character),
            KeySpec(id: "np-del", label: "⌫", subLabel: nil, output: nil, kind: .backspace, isPill: true),
        ],
    ]

    public static let quickEmojis: [String] = [
        "😀", "😅", "😂", "🥲", "😊", "😍", "🥳", "😎",
        "🤔", "🥺", "😭", "🤯", "😴", "🙏", "👍", "👏",
        "🔥", "✨", "❤️", "💯", "🎉", "☕️", "⌨️", "📝",
        "📌", "📋", "🔔", "⚡", "🌙", "☀️", "🚀", "💡",
    ]
}
