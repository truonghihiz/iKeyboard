import UIKit

public struct WordSuggestion: Equatable {
    public let displayTitle: String
    public let replacementWord: String
    public let isPrimary: Bool
    public let isLiteral: Bool
}

/// Zero-dictionary-overhead word prediction powered by UIKit's built-in UITextChecker.
public final class WordPredictionEngine {
    private let checker = UITextChecker()

    public init() {}

    public func suggestions(for contextBeforeCursor: String, language: String = "en_US") -> [WordSuggestion] {
        let token = trailingWord(in: contextBeforeCursor)
        guard !token.isEmpty else {
            return [
                WordSuggestion(displayTitle: "I'm", replacementWord: "I'm", isPrimary: false, isLiteral: false),
                WordSuggestion(displayTitle: "I", replacementWord: "I", isPrimary: false, isLiteral: false),
                WordSuggestion(displayTitle: "The", replacementWord: "The", isPrimary: false, isLiteral: false),
            ]
        }

        let nsToken = token as NSString
        let range = NSRange(location: 0, length: nsToken.length)
        var candidates: [String] = []

        if let completions = checker.completions(forPartialWordRange: range, in: token, language: language) {
            for word in completions where word.caseInsensitiveCompare(token) != .orderedSame {
                candidates.append(word)
                if candidates.count >= 2 { break }
            }
        }

        if candidates.count < 2 {
            let misspelled = checker.rangeOfMisspelledWord(in: token, range: range, startingAt: 0, wrap: false, language: language)
            if misspelled.location != NSNotFound,
               let guesses = checker.guesses(forWordRange: misspelled, in: token, language: language) {
                for guess in guesses where !candidates.contains(guess) && guess.caseInsensitiveCompare(token) != .orderedSame {
                    candidates.append(guess)
                    if candidates.count >= 2 { break }
                }
            }
        }

        let first = WordSuggestion(
            displayTitle: "\"\(token)\"",
            replacementWord: token,
            isPrimary: false,
            isLiteral: true
        )
        let secondText = candidates.first ?? token
        let second = WordSuggestion(
            displayTitle: secondText,
            replacementWord: secondText,
            isPrimary: candidates.first != nil,
            isLiteral: false
        )
        let thirdText = candidates.count > 1 ? candidates[1] : ""
        let third = WordSuggestion(
            displayTitle: thirdText,
            replacementWord: thirdText,
            isPrimary: false,
            isLiteral: false
        )
        return [first, second, third]
    }

    public func trailingWord(in text: String) -> String {
        var chars: [Character] = []
        for ch in text.reversed() {
            if ch.isLetter || ch == "'" {
                chars.append(ch)
            } else {
                break
            }
        }
        return String(chars.reversed())
    }
}
