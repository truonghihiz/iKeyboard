import XCTest
@testable import iKeyboard

final class KeyLayoutTests: XCTestCase {
    func testQwertyRowStructureMatchesReference() {
        let rows = KeyLayout.rows(for: .letters, shiftState: .lowercased)
        XCTAssertEqual(rows.count, 4)
        XCTAssertEqual(rows[0].map(\.label), ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"])
        XCTAssertEqual(rows[1].map(\.label), ["A", "S", "D", "F", "G", "H", "J", "K", "L"])
        XCTAssertEqual(rows[2].first?.kind, .shift)
        XCTAssertEqual(rows[2].last?.kind, .backspace)
        XCTAssertEqual(rows[3].map(\.kind), [.modeNumbers, .emoji, .space, .returnKey])

        // Output respects shift state while keycaps retain classic uppercase serif legends
        XCTAssertEqual(rows[0][0].output, "q")
        let shiftedRows = KeyLayout.rows(for: .letters, shiftState: .shifted)
        XCTAssertEqual(shiftedRows[0][0].output, "Q")
    }

    func testNumbersLayerMatchesPost2() {
        let rows = KeyLayout.rows(for: .numbers, shiftState: .lowercased)
        XCTAssertEqual(rows.count, 4)
        XCTAssertEqual(rows[0].map(\.label), ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"])
        XCTAssertEqual(rows[1].map(\.label), ["-", "/", ":", ";", "(", ")", "$", "@", "\""])
        XCTAssertEqual(rows[2].first?.kind, .modeSymbols)
        XCTAssertEqual(rows[2].last?.kind, .backspace)
        XCTAssertEqual(rows[3].first?.kind, .modeLetters)
    }

    func testNumpadMatchesPost1WithT9SubLabels() {
        let rows = KeyLayout.numpadRows
        XCTAssertEqual(rows.count, 4)
        XCTAssertTrue(rows.allSatisfy { $0.count == 3 })
        XCTAssertEqual(rows[0][1].label, "2")
        XCTAssertEqual(rows[0][1].subLabel, "ABC")
        XCTAssertEqual(rows[2][2].label, "9")
        XCTAssertEqual(rows[2][2].subLabel, "WXYZ")
        XCTAssertEqual(rows[3][0].kind, .decimal)
        XCTAssertEqual(rows[3][1].label, "0")
        XCTAssertEqual(rows[3][2].kind, .backspace)
        XCTAssertTrue(rows[3][2].isPill)
    }
}
