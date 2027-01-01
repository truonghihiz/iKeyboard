import XCTest
@testable import iKeyboard

final class ClipboardStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: ClipboardStore!

    override func setUp() {
        super.setUp()
        suiteName = "com.ikeyboard.tests.clipboard.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        store = ClipboardStore(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testAddDeduplicateAndOrderNewestFirst() {
        let t1 = Date(timeIntervalSince1970: 100)
        let t2 = Date(timeIntervalSince1970: 200)
        let t3 = Date(timeIntervalSince1970: 300)

        store.add("First item", now: t1)
        store.add("Second item", now: t2)
        store.add("First item", now: t3)

        let items = store.items()
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].text, "First item")
        XCTAssertEqual(items[1].text, "Second item")
    }

    func testPinnedItemsStayOnTopAndSurviveClearUnpinned() {
        let t1 = Date(timeIntervalSince1970: 100)
        let t2 = Date(timeIntervalSince1970: 200)

        let first = store.add("Email: me@example.com", now: t1)!
        store.add("Temporary OTP 123456", now: t2)
        store.togglePin(id: first.id)

        XCTAssertEqual(store.items().first?.id, first.id)
        XCTAssertTrue(store.items().first?.isPinned == true)

        store.clearUnpinned()
        XCTAssertEqual(store.items().count, 1)
        XCTAssertEqual(store.items().first?.text, "Email: me@example.com")
    }

    func testEmptyOrWhitespaceIgnored() {
        XCTAssertNil(store.add("   \n\t  "))
        XCTAssertTrue(store.items().isEmpty)
    }

    func testTrimsUnpinnedWhenExceedingMaxItems() {
        let base = Date(timeIntervalSince1970: 1000)
        let pinned = store.add("Pinned forever", now: base)!
        store.togglePin(id: pinned.id)

        for i in 1...(ClipboardStore.maxItems + 10) {
            store.add("Item \(i)", now: base.addingTimeInterval(Double(i)))
        }

        let all = store.items()
        XCTAssertEqual(all.count, ClipboardStore.maxItems)
        XCTAssertEqual(all.first?.id, pinned.id)
    }
}
