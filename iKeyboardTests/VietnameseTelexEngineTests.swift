import XCTest
@testable import iKeyboard

final class VietnameseTelexEngineTests: XCTestCase {
    private func simulate(_ sequence: String) -> String {
        var buffer = ""
        for ch in sequence {
            let s = String(ch)
            if let res = VietnameseTelexEngine.transform(contextBeforeCursor: buffer, typed: s) {
                buffer.removeLast(min(res.deleteCount, buffer.count))
                buffer.append(res.insertText)
            } else {
                buffer.append(s)
            }
        }
        return buffer
    }

    func testBasicVowelsAndConsonantD() {
        XCTAssertEqual(simulate("ddi"), "đi")
        XCTAssertEqual(simulate("DDi"), "Đi")
        XCTAssertEqual(simulate("awng"), "ăng")
        XCTAssertEqual(simulate("caan"), "cân")
        XCTAssertEqual(simulate("vieetj"), "việt")
        XCTAssertEqual(simulate("tooi"), "tôi")
        XCTAssertEqual(simulate("mow"), "mơ")
        XCTAssertEqual(simulate("tuw"), "tư")
        XCTAssertEqual(simulate("thuowng"), "thương")
    }

    func testTonesAndRemoval() {
        XCTAssertEqual(simulate("tieengs"), "tiếng")
        XCTAssertEqual(simulate("huyeenf"), "huyền")
        XCTAssertEqual(simulate("hoir"), "hỏi")
        XCTAssertEqual(simulate("ngax"), "ngã")
        XCTAssertEqual(simulate("nawngj"), "nặng")
        XCTAssertEqual(simulate("tieengsz"), "tiêng")
    }

    func testUndoDoubleModifiers() {
        XCTAssertEqual(simulate("ddd"), "dd")
        XCTAssertEqual(simulate("aaa"), "aa")
        XCTAssertEqual(simulate("eee"), "ee")
        XCTAssertEqual(simulate("ooo"), "oo")
        XCTAssertEqual(simulate("aww"), "aw")
    }

    func testUppercasePreservation() {
        XCTAssertEqual(simulate("VIEETJ"), "VIỆT")
        XCTAssertEqual(simulate("HANOI"), "HANOI")
    }
}
