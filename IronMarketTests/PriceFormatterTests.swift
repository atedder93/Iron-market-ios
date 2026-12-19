import XCTest
@testable import IronMarket

final class PriceFormatterTests: XCTestCase {
    func testWholeDollarAmountsOmitCents() {
        XCTAssertEqual(PriceFormatter.usd(fromCents: 4_650_000), "$46,500")
        XCTAssertEqual(PriceFormatter.usd(fromCents: 0), "$0")
    }

    func testAmountsWithCentsKeepTwoFractionDigits() {
        XCTAssertEqual(PriceFormatter.usd(fromCents: 2_899_500), "$28,995")
        XCTAssertEqual(PriceFormatter.usd(fromCents: 1_429_900), "$14,299")
        XCTAssertEqual(PriceFormatter.usd(fromCents: 749_900), "$7,499")
        XCTAssertEqual(PriceFormatter.usd(fromCents: 199), "$1.99")
    }
}
