import Foundation

/// Lightweight, deterministic offline Vietnamese Telex engine for iKeyboard.
/// Operates purely on the current word before the cursor with zero dictionary allocations.
public enum VietnameseTelexEngine {
    public struct Result: Equatable {
        public let deleteCount: Int
        public let insertText: String
    }

    private enum Tone: Int, CaseIterable {
        case none = 0
        case acute = 1     // s (sắc)
        case grave = 2     // f (huyền)
        case hook = 3      // r (hỏi)
        case tilde = 4     // x (ngã)
        case dotBelow = 5  // j (nặng)
    }

    private enum VowelBase: String, CaseIterable {
        case a, aw, aa, e, ee, i, o, oo, ow, u, uw, y
    }

    private static let vowelTable: [VowelBase: [Character]] = [
        .a:  ["a", "á", "à", "ả", "ã", "ạ"],
        .aw: ["ă", "ắ", "ằ", "ẳ", "ẵ", "ặ"],
        .aa: ["â", "ấ", "ầ", "ẩ", "ẫ", "ậ"],
        .e:  ["e", "é", "è", "ẻ", "ẽ", "ẹ"],
        .ee: ["ê", "ế", "ề", "ể", "ễ", "ệ"],
        .i:  ["i", "í", "ì", "ỉ", "ĩ", "ị"],
        .o:  ["o", "ó", "ò", "ỏ", "õ", "ọ"],
        .oo: ["ô", "ố", "ồ", "ổ", "ỗ", "ộ"],
        .ow: ["ơ", "ớ", "ờ", "ở", "ỡ", "ợ"],
        .u:  ["u", "ú", "ù", "ủ", "ũ", "ụ"],
        .uw: ["ư", "ứ", "ừ", "ử", "ữ", "ự"],
        .y:  ["y", "ý", "ỳ", "ỷ", "ỹ", "ỵ"],
    ]

    private static let charLookup: [Character: (VowelBase, Tone, Bool)] = {
        var map: [Character: (VowelBase, Tone, Bool)] = [:]
        for (base, forms) in vowelTable {
            for (toneIdx, ch) in forms.enumerated() {
                let tone = Tone(rawValue: toneIdx) ?? .none
                map[ch] = (base, tone, false)
                if let upper = String(ch).uppercased().first {
                    map[upper] = (base, tone, true)
                }
            }
        }
        return map
    }()

    /// Processes a single typed ASCII letter against the trailing context before the cursor.
    /// Returns `nil` when no Telex transformation applies (caller should insert `typed` verbatim).
    public static func transform(contextBeforeCursor: String, typed: String) -> Result? {
        guard typed.count == 1, let typedChar = typed.first else { return nil }
        let lowerTyped = Character(String(typedChar).lowercased())

        // Extract the trailing word (letters only) immediately before cursor.
        let word = trailingWord(in: contextBeforeCursor)
        guard !word.isEmpty, word.count <= 14 else { return nil }

        var chars = Array(word)

        // 1. Tone removal with 'z'
        if lowerTyped == "z" {
            if let transformed = removeAnyTone(in: chars) {
                return Result(deleteCount: chars.count, insertText: String(transformed))
            }
            return nil
        }

        // 2. Tone mark keys: s, f, r, x, j
        if let tone = toneKey(lowerTyped) {
            if let transformed = applyTone(tone, to: chars) {
                return Result(deleteCount: chars.count, insertText: String(transformed))
            }
            return nil
        }

        // 3. Consonant 'dd' -> 'đ' (and undo 'đ' + 'd' -> 'dd')
        if lowerTyped == "d" {
            if let last = chars.last {
                if last == "d" || last == "D" {
                    chars[chars.count - 1] = (last == "D") ? "Đ" : "đ"
                    return Result(deleteCount: chars.count, insertText: String(chars))
                } else if last == "đ" || last == "Đ" {
                    chars[chars.count - 1] = (last == "Đ") ? "D" : "d"
                    chars.append(typedChar)
                    return Result(deleteCount: word.count, insertText: String(chars))
                }
            }
        }

        // 4. Circumflex double vowel: aa -> â, ee -> ê, oo -> ô (and undo)
        if lowerTyped == "a" || lowerTyped == "e" || lowerTyped == "o" {
            if let result = applyCircumflex(lowerTyped, typedChar: typedChar, chars: chars) {
                return result
            }
        }

        // 5. Horn / breve with 'w': aw -> ă, ow -> ơ, uw -> ư, uow -> ươ
        if lowerTyped == "w" {
            if let result = applyWModifier(typedChar: typedChar, chars: chars) {
                return result
            }
        }

        return nil
    }

    private static func trailingWord(in text: String) -> String {
        var reversed: [Character] = []
        for ch in text.reversed() {
            if ch.isLetter {
                reversed.append(ch)
            } else {
                break
            }
        }
        return String(reversed.reversed())
    }

    private static func toneKey(_ ch: Character) -> Tone? {
        switch ch {
        case "s": return .acute
        case "f": return .grave
        case "r": return .hook
        case "x": return .tilde
        case "j": return .dotBelow
        default: return nil
        }
    }

    private static func makeChar(_ base: VowelBase, tone: Tone, isUpper: Bool) -> Character {
        let ch = vowelTable[base]?[tone.rawValue] ?? "a"
        return isUpper ? (String(ch).uppercased().first ?? ch) : ch
    }

    private static func vowelIndices(in chars: [Character]) -> [Int] {
        var indices: [Int] = []
        for (i, ch) in chars.enumerated() {
            guard charLookup[ch] != nil else { continue }
            // Skip 'u' in "qu..." and 'i' in "gi..." when followed by another vowel.
            let lower = String(ch).lowercased()
            if lower == "u", i > 0, String(chars[i - 1]).lowercased() == "q", i + 1 < chars.count, charLookup[chars[i + 1]] != nil {
                continue
            }
            if lower == "i", i > 0, String(chars[i - 1]).lowercased() == "g", i + 1 < chars.count, charLookup[chars[i + 1]] != nil {
                continue
            }
            indices.append(i)
        }
        return indices
    }

    private static func toneTargetIndex(in chars: [Character], vowelPositions: [Int]) -> Int? {
        guard !vowelPositions.isEmpty else { return nil }
        if vowelPositions.count == 1 { return vowelPositions[0] }

        // If any vowel already has circumflex/horn/breve (ă, â, ê, ô, ơ, ư), prefer it (preferring ơ in ươ).
        let modified = vowelPositions.filter { idx in
            guard let (base, _, _) = charLookup[chars[idx]] else { return false }
            return base == .aw || base == .aa || base == .ee || base == .oo || base == .ow || base == .uw
        }
        if let lastModified = modified.last {
            return lastModified
        }

        if vowelPositions.count >= 3 {
            return vowelPositions[1]
        }

        // Two plain vowels: if there is a trailing consonant (closed syllable), put tone on the second vowel;
        // otherwise put tone on the first vowel (except oa/oe/uy -> second vowel).
        let firstIdx = vowelPositions[0]
        let secondIdx = vowelPositions[1]
        let hasTrailingConsonant = secondIdx < chars.count - 1
        if hasTrailingConsonant {
            return secondIdx
        }
        if let b1 = charLookup[chars[firstIdx]]?.0, let b2 = charLookup[chars[secondIdx]]?.0 {
            if (b1 == .o && (b2 == .a || b2 == .e)) || (b1 == .u && b2 == .y) {
                return secondIdx
            }
        }
        return firstIdx
    }

    private static func removeAnyTone(in chars: [Character]) -> [Character]? {
        var copy = chars
        var changed = false
        for i in copy.indices {
            if let (base, tone, upper) = charLookup[copy[i]], tone != .none {
                copy[i] = makeChar(base, tone: .none, isUpper: upper)
                changed = true
            }
        }
        return changed ? copy : nil
    }

    private static func applyTone(_ tone: Tone, to chars: [Character]) -> [Character]? {
        let positions = vowelIndices(in: chars)
        guard let target = toneTargetIndex(in: chars, vowelPositions: positions) else { return nil }

        // Check existing tone in the word for undo behavior (pressing same tone twice restores ASCII).
        var existingTone: Tone = .none
        for idx in positions {
            if let (_, t, _) = charLookup[chars[idx]], t != .none {
                existingTone = t
                break
            }
        }

        var copy = chars
        // Clear any previous tone across vowels.
        for idx in positions {
            if let (base, _, upper) = charLookup[copy[idx]] {
                copy[idx] = makeChar(base, tone: .none, isUpper: upper)
            }
        }

        if existingTone == tone {
            return nil
        }

        if let (base, _, upper) = charLookup[copy[target]] {
            copy[target] = makeChar(base, tone: tone, isUpper: upper)
            return copy
        }
        return nil
    }

    private static func applyCircumflex(_ key: Character, typedChar: Character, chars: [Character]) -> Result? {
        let targetPlain: VowelBase
        let targetCircumflex: VowelBase
        switch key {
        case "a": targetPlain = .a; targetCircumflex = .aa
        case "e": targetPlain = .e; targetCircumflex = .ee
        case "o": targetPlain = .o; targetCircumflex = .oo
        default: return nil
        }

        var copy = chars
        // Search from end for a matching plain or circumflex vowel.
        for i in stride(from: copy.count - 1, through: 0, by: -1) {
            guard let (base, tone, upper) = charLookup[copy[i]] else { continue }
            if base == targetPlain {
                copy[i] = makeChar(targetCircumflex, tone: tone, isUpper: upper)
                return Result(deleteCount: chars.count, insertText: String(copy))
            } else if base == targetCircumflex {
                // Undo circumflex -> plain + literal typed key
                copy[i] = makeChar(targetPlain, tone: tone, isUpper: upper)
                copy.append(typedChar)
                return Result(deleteCount: chars.count, insertText: String(copy))
            }
        }
        return nil
    }

    private static func applyWModifier(typedChar: Character, chars: [Character]) -> Result? {
        var copy = chars

        // Handle "uo" -> "ươ" compound first
        if copy.count >= 2 {
            for i in stride(from: copy.count - 2, through: 0, by: -1) {
                if let (b1, t1, u1) = charLookup[copy[i]],
                   let (b2, t2, u2) = charLookup[copy[i + 1]],
                   (b1 == .u || b1 == .uw), (b2 == .o || b2 == .ow) {
                    if b1 == .uw && b2 == .ow {
                        copy[i] = makeChar(.u, tone: t1, isUpper: u1)
                        copy[i + 1] = makeChar(.o, tone: t2, isUpper: u2)
                        copy.append(typedChar)
                        return Result(deleteCount: chars.count, insertText: String(copy))
                    } else {
                        copy[i] = makeChar(.uw, tone: t1, isUpper: u1)
                        copy[i + 1] = makeChar(.ow, tone: t2, isUpper: u2)
                        return Result(deleteCount: chars.count, insertText: String(copy))
                    }
                }
            }
        }

        // Single vowel a -> ă, o -> ơ, u -> ư (or undo)
        for i in stride(from: copy.count - 1, through: 0, by: -1) {
            guard let (base, tone, upper) = charLookup[copy[i]] else { continue }
            switch base {
            case .a:
                copy[i] = makeChar(.aw, tone: tone, isUpper: upper)
                return Result(deleteCount: chars.count, insertText: String(copy))
            case .o:
                copy[i] = makeChar(.ow, tone: tone, isUpper: upper)
                return Result(deleteCount: chars.count, insertText: String(copy))
            case .u:
                copy[i] = makeChar(.uw, tone: tone, isUpper: upper)
                return Result(deleteCount: chars.count, insertText: String(copy))
            case .aw:
                copy[i] = makeChar(.a, tone: tone, isUpper: upper)
                copy.append(typedChar)
                return Result(deleteCount: chars.count, insertText: String(copy))
            case .ow:
                copy[i] = makeChar(.o, tone: tone, isUpper: upper)
                copy.append(typedChar)
                return Result(deleteCount: chars.count, insertText: String(copy))
            case .uw:
                copy[i] = makeChar(.u, tone: tone, isUpper: upper)
                copy.append(typedChar)
                return Result(deleteCount: chars.count, insertText: String(copy))
            default:
                continue
            }
        }
        return nil
    }
}
