import Foundation

public struct ClipboardItem: Codable, Identifiable, Equatable {
    public let id: UUID
    public let text: String
    public let createdAt: Date
    public var isPinned: Bool

    public init(id: UUID = UUID(), text: String, createdAt: Date = Date(), isPinned: Bool = false) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.isPinned = isPinned
    }
}

/// Multi-item clipboard history manager (Windows Win+V style) persisted in the shared App Group.
public final class ClipboardStore {
    public static let shared = ClipboardStore()
    public static let maxItems = 40
    public static let maxCharactersPerItem = 2000

    private let storageKey = "ikeyboard.clipboard.history.v1"
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults? = UserDefaults(suiteName: SharedSettings.appGroupID)) {
        self.defaults = defaults ?? .standard
    }

    public func items() -> [ClipboardItem] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? decoder.decode([ClipboardItem].self, from: data) else {
            return []
        }
        return sortItems(decoded)
    }

    @discardableResult
    public func add(_ rawText: String, now: Date = Date()) -> ClipboardItem? {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let clipped = String(rawText.prefix(Self.maxCharactersPerItem))
        var current = items()

        if let existingIndex = current.firstIndex(where: { $0.text == clipped }) {
            let existing = current.remove(at: existingIndex)
            let updated = ClipboardItem(
                id: existing.id,
                text: existing.text,
                createdAt: now,
                isPinned: existing.isPinned
            )
            current.insert(updated, at: 0)
            save(current)
            return updated
        }

        let item = ClipboardItem(text: clipped, createdAt: now, isPinned: false)
        current.insert(item, at: 0)
        current = trimExcess(current)
        save(current)
        return item
    }

    public func togglePin(id: UUID) {
        var current = items()
        guard let index = current.firstIndex(where: { $0.id == id }) else { return }
        current[index].isPinned.toggle()
        save(current)
    }

    public func delete(id: UUID) {
        var current = items()
        current.removeAll { $0.id == id }
        save(current)
    }

    public func clearUnpinned() {
        let remaining = items().filter { $0.isPinned }
        save(remaining)
    }

    public func clearAll() {
        defaults.removeObject(forKey: storageKey)
    }

    private func sortItems(_ list: [ClipboardItem]) -> [ClipboardItem] {
        list.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned && !rhs.isPinned
            }
            return lhs.createdAt > rhs.createdAt
        }
    }

    private func trimExcess(_ list: [ClipboardItem]) -> [ClipboardItem] {
        var sorted = sortItems(list)
        while sorted.count > Self.maxItems {
            if let lastUnpinned = sorted.lastIndex(where: { !$0.isPinned }) {
                sorted.remove(at: lastUnpinned)
            } else {
                sorted.removeLast()
            }
        }
        return sorted
    }

    private func save(_ list: [ClipboardItem]) {
        let sorted = sortItems(list)
        if let data = try? encoder.encode(sorted) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
